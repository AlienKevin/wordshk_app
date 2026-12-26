use std::collections::BinaryHeap;
use std::io::Cursor;
use std::time::Instant;

use crate::frb_generated::StreamSink;
use flutter_rust_bridge::frb;
use itertools::Itertools;
use lazy_static::lazy_static;
use once_cell::sync::Lazy;
use parking_lot::RwLock;
use wordshk_tools::dict::clause_to_string;
use wordshk_tools::english_index::EnglishSearchRank;
pub use wordshk_tools::jyutping::Romanization;
use wordshk_tools::jyutping::{LaxJyutPing, LaxJyutPings};
use wordshk_tools::lean_rich_dict::to_lean_rich_entry;
use wordshk_tools::rich_dict::RichEntry;
use wordshk_tools::search::VariantMapLike;
use wordshk_tools::search::{self, CombinedSearchRank, RichDictLike};
pub use wordshk_tools::search::{MatchedInfix, MatchedSegment, Script};
use wordshk_tools::sqlite_db::SqliteDb;

pub struct CombinedSearchResults {
    // First Option<usize> is the score
    pub variant_results: (Option<u32>, Vec<VariantSearchResult>),
    pub mandarin_variant_results: (Option<u32>, Vec<MandarinVariantSearchResult>),
    pub pr_results: (Option<u32>, Vec<PrSearchResult>),
    pub english_results: (Option<u32>, Vec<EnglishSearchResult>),
    pub eg_results: (Option<u32>, Vec<EgSearchResult>),
}

#[frb(mirror(Script))]
pub enum _Script {
    Simplified,
    Traditional,
}

#[frb(mirror(Romanization))]
pub enum _Romanization {
    Jyutping,
    Yale,
}

#[frb(mirror(MatchedSegment))]
pub struct _MatchedSegment {
    segment: String,
    matched: bool,
}

pub struct PrSearchResult {
    pub id: u32,
    pub variants: Vec<String>,
    pub matched_pr: Vec<MatchedSegment>,
    pub yues: Vec<String>,
    pub engs: Vec<String>,
}

#[frb(mirror(MatchedInfix))]
pub struct _MatchedInfix {
    prefix: String,
    query: String,
    suffix: String,
}

pub struct VariantSearchResult {
    pub id: u32,
    pub matched_variant: MatchedInfix,
    pub prs: Vec<String>,
    pub yues: Vec<String>,
    pub engs: Vec<String>,
}

pub struct MandarinVariantSearchResult {
    pub id: u32,
    pub variant: String,
    pub matched_mandarin_variant: MatchedInfix,
    pub prs: Vec<String>,
    pub yue: String,
    pub eng: String,
}

pub struct EnglishSearchResult {
    pub id: u32,
    pub def_index: u32,
    pub variants: Vec<(String, String)>,
    pub matched_eng: Vec<MatchedSegment>,
}

pub struct EgSearchResult {
    pub id: u32,
    pub def_index: u32,
    pub eg_index: u32,
    pub matched_eg: MatchedInfix,
}

pub struct EntrySummary {
    pub variant_trad: String,
    pub variant_simp: String,
    pub prs: Vec<String>,
    pub defs: Vec<EntryDef>,
}

lazy_static! {
    static ref log_stream_sink: RwLock<Option<StreamSink<String>>> = RwLock::new(None);
}

pub fn create_log_stream(s: StreamSink<String>) {
    *log_stream_sink.write() = Some(s);
}

macro_rules! log {
    ($t:expr, $msg:expr $(, $args:expr)*) => {{
        let message = format!($msg $(, $args)*);
        let elapsed_time = $t.elapsed().as_micros();
        let log_message = format!("{} ({}µs)", message, elapsed_time);
        if let Some(sink) = log_stream_sink.read().as_ref() {
            let _ = sink.add(log_message);
        }
        // Update time
        $t = Instant::now();
    }};
}

static API: Lazy<RwLock<Option<SqliteDb>>> = Lazy::new(|| RwLock::new(None));

#[frb(init)]
pub fn init_utils() {
    // Default utilities - feel free to customize
    flutter_rust_bridge::setup_default_user_utils();
}

pub fn init_api(dict_path: String, dict_zip: Vec<u8>) {
    let mut api = API.write();

    let mut t = Instant::now();

    if !dict_zip.is_empty() {
        let mut archive = flate2::read::GzDecoder::new(Cursor::new(dict_zip));
        let mut file = std::fs::File::create(&dict_path).unwrap();
        std::io::copy(&mut archive, &mut file).unwrap();
        log!(t, "Extracted new dictionary database");
    }

    let dict = SqliteDb::new(&dict_path);
    *api = Some(dict);

    if let Some(sink) = log_stream_sink.read().as_ref() {
        let _ = sink.add("Initialized API".to_string());
    }
}

pub fn get_entry_summaries(entry_ids: Vec<u32>, romanization: Romanization) -> Vec<EntrySummary> {
    let summaries = entry_ids
        .into_iter()
        .filter_map(|entry_id| {
            let api = API.read();
            let api = api.as_ref().unwrap();
            let entry = api.get_entry(entry_id)?;
            let variant = entry.variants.0.first()?;
            let defs = get_entry_defs(&entry);
            Some(EntrySummary {
                variant_trad: variant.word.clone(),
                variant_simp: variant.word_simp.clone(),
                prs: extract_standard_prs(&variant.prs, romanization),
                defs,
            })
        })
        .collect();
    summaries
}

pub fn combined_search(
    capacity: u32,
    query: String,
    script: Script,
    romanization: Romanization,
) -> CombinedSearchResults {
    let api = API.read();
    let api = api.as_ref().unwrap();
    let CombinedSearchRank {
        variant: variant_ranks,
        mandarin_variant: mandarin_variant_ranks,
        pr: pr_ranks,
        english: english_ranks,
        eg: eg_ranks,
    } = &mut search::combined_search(api, &query, script, romanization);
    CombinedSearchResults {
        variant_results: variant_ranks_to_results(
            variant_ranks,
            api,
            script,
            romanization,
            capacity,
        ),
        mandarin_variant_results: mandarin_variant_ranks_to_results(
            mandarin_variant_ranks,
            api,
            script,
            romanization,
            capacity,
        ),
        pr_results: pr_ranks_to_results(pr_ranks, api, script, capacity),
        english_results: english_ranks_to_results(
            english_ranks,
            api,
            script,
            romanization,
            capacity,
        ),
        eg_results: eg_ranks_to_results(eg_ranks, capacity),
    }
}

pub fn eg_search(capacity: u32, query: String, script: Script) -> Vec<EgSearchResult> {
    let api = API.read();
    let api = api.as_ref().unwrap();
    let mut ranks = search::eg_search(api, &query, script);
    let mut results = vec![];
    let mut i = 0;
    while ranks.len() > 0 && i < capacity {
        let search::EgSearchRank {
            id,
            def_index,
            eg_index,
            matched_eg,
            ..
        } = ranks.pop().unwrap();
        results.push(EgSearchResult {
            id: id as u32,
            def_index: def_index as u32,
            eg_index: eg_index as u32,
            matched_eg,
        });
        i += 1;
    }
    results
}

// Web links and synced history can reference entries that are newer than the
// bundled dictionary. The upstream group lookup assumes the row still exists.
fn entry_group_json(api: &SqliteDb, id: u32) -> Vec<String> {
    let group = api.conn().query_row(
        "SELECT group_ids FROM entry_group_index WHERE entry_id = ?",
        [id],
        |row| row.get::<_, String>(0),
    );
    let ids = group
        .ok()
        .and_then(|json| serde_json::from_str::<Vec<u32>>(&json).ok())
        .unwrap_or_else(|| vec![id]);
    ids.into_iter()
        .filter_map(|entry_id| api.get_entry(entry_id))
        .filter_map(|entry| serde_json::to_string(&to_lean_rich_entry(&entry)).ok())
        .collect()
}

pub fn get_entry_group_json(id: u32) -> Vec<String> {
    let api = API.read();
    api.as_ref()
        .map(|db| entry_group_json(db, id))
        .unwrap_or_default()
}

pub fn get_entry_id(query: String, script: Script) -> Option<u32> {
    let api = API.read();
    let api = api.as_ref().unwrap();
    api.get(&query, script).map(|id| id as u32)
}

fn jyutping_to_standard_romanization(
    pr: &LaxJyutPing,
    romanization: Romanization,
) -> Option<String> {
    match romanization {
        Romanization::Jyutping => pr.to_jyutpings().map(|jyutpings| {
            jyutpings
                .iter()
                .map(|jyutping| jyutping.to_string())
                .join(" ")
        }),
        Romanization::Yale => {
            let yale = pr.to_yale();
            if yale.is_empty() {
                None
            } else {
                Some(yale)
            }
        }
    }
}

fn extract_standard_prs(jyutpings: &LaxJyutPings, romanization: Romanization) -> Vec<String> {
    jyutpings
        .0
        .iter()
        .filter_map(|pr| jyutping_to_standard_romanization(pr, romanization))
        .collect()
}

fn variant_ranks_to_results(
    variant_ranks: &mut BinaryHeap<search::VariantSearchRank>,
    dict: &dyn RichDictLike,
    script: Script,
    romanization: Romanization,
    capacity: u32,
) -> (Option<u32>, Vec<VariantSearchResult>) {
    let mut variant_search_results = vec![];
    let mut i = 0;
    let max_score = variant_ranks.peek().map(|rank| {
        let m = &rank.matched_variant;
        100u32
            .saturating_sub(m.prefix.chars().count() as u32)
            .saturating_sub(m.suffix.chars().count() as u32)
    });
    while !variant_ranks.is_empty() && i < capacity {
        let search::VariantSearchRank {
            id,
            matched_variant,
            variant_index,
            ..
        } = variant_ranks.pop().unwrap();
        let Some(entry) = dict.get_entry(id) else {
            continue;
        };
        let Some(variant) = entry.variants.0.get(variant_index) else {
            continue;
        };
        let defs = get_entry_defs(&entry);
        variant_search_results.push(VariantSearchResult {
            id: id as u32,
            matched_variant: matched_variant.clone(),
            prs: extract_standard_prs(&variant.prs, romanization),
            yues: defs
                .iter()
                .map(|def| match script {
                    Script::Traditional => def.yue_trad.clone(),
                    Script::Simplified => def.yue_simp.clone(),
                })
                .collect(),
            engs: defs.iter().map(|def| def.eng.clone()).collect(),
        });
        i += 1;
    }
    (max_score, variant_search_results)
}

fn mandarin_variant_ranks_to_results(
    variant_ranks: &mut BinaryHeap<search::VariantSearchRank>,
    dict: &dyn RichDictLike,
    script: Script,
    romanization: Romanization,
    capacity: u32,
) -> (Option<u32>, Vec<MandarinVariantSearchResult>) {
    let mut variant_search_results = vec![];
    let mut i = 0;
    let max_score = variant_ranks.peek().map(|rank| {
        let m = &rank.matched_variant;
        100u32
            .saturating_sub(m.prefix.chars().count() as u32)
            .saturating_sub(m.suffix.chars().count() as u32)
    });
    while !variant_ranks.is_empty() && i < capacity {
        let search::VariantSearchRank {
            id,
            matched_variant: matched_mandarin_variant,
            variant_index: mandarin_variant_index,
            ..
        } = variant_ranks.pop().unwrap();
        let Some(entry) = dict.get_entry(id) else {
            continue;
        };
        let Some(first_variant) = entry.variants.0.first() else {
            continue;
        };
        // Mandarin indices refer to the original definitions. Summary lists
        // omit definitions without English and therefore have different indices.
        let Some(matched_def) = entry
            .mandarin_variants
            .0
            .get(mandarin_variant_index)
            .and_then(|variant| variant.def_indices.iter().find_map(|&i| entry.defs.get(i)))
        else {
            continue;
        };
        variant_search_results.push(MandarinVariantSearchResult {
            id: id as u32,
            variant: match script {
                Script::Traditional => &first_variant.word,
                Script::Simplified => &first_variant.word_simp,
            }
            .clone(),
            matched_mandarin_variant: matched_mandarin_variant.clone(),
            prs: extract_standard_prs(&first_variant.prs, romanization),
            yue: clause_to_string(match script {
                Script::Traditional => &matched_def.yue,
                Script::Simplified => &matched_def.yue_simp,
            }),
            eng: matched_def
                .eng
                .as_ref()
                .map(clause_to_string)
                .unwrap_or_default(),
        });
        i += 1;
    }
    (max_score, variant_search_results)
}

fn pr_ranks_to_results(
    pr_ranks: &mut BinaryHeap<search::PrSearchRank>,
    dict: &dyn RichDictLike,
    script: Script,
    capacity: u32,
) -> (Option<u32>, Vec<PrSearchResult>) {
    let mut pr_search_results = vec![];
    let mut i = 0;
    let max_score = pr_ranks.peek().map(|rank| rank.score as u32);
    while !pr_ranks.is_empty() && i < capacity {
        let search::PrSearchRank {
            id,
            variants,
            matched_pr,
            ..
        } = pr_ranks.pop().unwrap();
        let Some(entry) = dict.get_entry(id) else {
            continue;
        };
        let defs = get_entry_defs(&entry);
        pr_search_results.push(PrSearchResult {
            id: id as u32,
            variants,
            matched_pr,
            yues: defs
                .iter()
                .map(|def| match script {
                    Script::Traditional => def.yue_trad.clone(),
                    Script::Simplified => def.yue_simp.clone(),
                })
                .collect(),
            engs: defs.iter().map(|def| def.eng.clone()).collect(),
        });
        i += 1;
    }
    (max_score, pr_search_results)
}

pub struct EntryDef {
    pub yue_trad: String,
    pub yue_simp: String,
    pub eng: String,
}

fn get_entry_defs(entry: &RichEntry) -> Vec<EntryDef> {
    let defs: &Vec<wordshk_tools::rich_dict::RichDef> = &entry.defs;
    defs.iter()
        .filter_map(|def| {
            def.eng
                .as_ref()
                .map(|def| {
                    let result = clause_to_string(&def);
                    result
                })
                .map(|eng| EntryDef {
                    yue_trad: clause_to_string(&def.yue),
                    yue_simp: clause_to_string(&def.yue_simp),
                    eng,
                })
        })
        .collect()
}

fn english_ranks_to_results(
    english_ranks: &mut BinaryHeap<EnglishSearchRank>,
    dict: &dyn RichDictLike,
    script: Script,
    romanization: Romanization,
    capacity: u32,
) -> (Option<u32>, Vec<EnglishSearchResult>) {
    let mut english_search_results = vec![];
    let mut i = 0;
    let max_score = english_ranks.peek().map(|rank| {
        // If the query appears in the English definition, give it a score of 100
        if rank.matched_eng.iter().any(|segment| segment.matched) {
            100
        } else {
            rank.score as u32
        }
    });
    while !english_ranks.is_empty() && i < capacity {
        let entry = english_ranks.pop().unwrap();
        let Some(source) = dict.get_entry(entry.entry_id) else {
            continue;
        };
        let variants = search::pick_variants(&source.variants, script);
        english_search_results.push(EnglishSearchResult {
            id: entry.entry_id as u32,
            def_index: entry.def_index as u32,
            variants: variants
                .0
                .iter()
                .map(|v| {
                    (
                        v.word.clone(),
                        extract_standard_prs(&v.prs, romanization).join(", "),
                    )
                })
                .collect(),
            matched_eng: entry.matched_eng.clone(),
        });
        i += 1;
    }
    (max_score, english_search_results)
}

fn eg_ranks_to_results(
    eg_ranks: &mut BinaryHeap<search::EgSearchRank>,
    capacity: u32,
) -> (Option<u32>, Vec<EgSearchResult>) {
    let mut eg_search_results = vec![];
    let mut i = 0;
    let max_score = eg_ranks
        .peek()
        .map(|rank| 100u32.saturating_sub(rank.matched_eg.prefix.chars().count() as u32));
    while !eg_ranks.is_empty() && i < capacity {
        let entry = eg_ranks.pop().unwrap();
        eg_search_results.push(EgSearchResult {
            id: entry.id as u32,
            def_index: entry.def_index as u32,
            eg_index: entry.eg_index as u32,
            matched_eg: entry.matched_eg.clone(),
        });
        i += 1;
    }
    (max_score, eg_search_results)
}

#[cfg(test)]
mod tests {
    use super::*;
    use wordshk_tools::rich_dict::RichDict;

    fn lookup(indices: &[usize], variant_index: usize) -> Vec<MandarinVariantSearchResult> {
        let entry: RichEntry = serde_json::from_value(serde_json::json!({
            "i": 1, "v": [{"w":"例","ws":"例","p":[]}],
            "p":[], "l":[], "s":[], "ss":[], "a":[], "as":[], "pb":false,
            "m":[{"ws":"例子","d":indices}],
            "d":[
                {"y":[[["T","甲"]]],"ys":[[["T","甲"]]],"e":[[["T","A"]]],"eg":[]},
                {"y":[[["T","乙"]]],"ys":[[["T","乙"]]],"e":null,"eg":[]},
                {"y":[[["T","丙"]]],"ys":[[["T","丙"]]],"e":null,"eg":[]},
                {"y":[[["T","丁"]]],"ys":[[["T","丁"]]],"e":[[["T","D"]]],"eg":[]}
            ]
        }))
        .unwrap();
        let dict = RichDict::from([(entry.id, entry)]);
        let mut ranks = BinaryHeap::from([search::VariantSearchRank {
            id: 1,
            def_len: 4,
            variant_index,
            variant: "例子".into(),
            occurrence_index: 0,
            length_diff: 0,
            frequency_count: 1,
            matched_variant: MatchedInfix {
                prefix: "".into(),
                query: "例子".into(),
                suffix: "".into(),
            },
        }]);
        mandarin_variant_ranks_to_results(
            &mut ranks,
            &dict,
            Script::Traditional,
            Romanization::Jyutping,
            100,
        )
        .1
    }

    #[test]
    fn mandarin_keeps_original_definition_indices() {
        let result = lookup(&[3], 0);
        assert_eq!(result[0].yue, "丁");
        assert_eq!(result[0].eng, "D");
        let untranslated = lookup(&[1], 0);
        assert_eq!(untranslated[0].yue, "乙");
        assert!(untranslated[0].eng.is_empty());
    }

    #[test]
    fn skips_stale_or_missing_dictionary_indices() {
        assert!(lookup(&[], 0).is_empty());
        assert!(lookup(&[55], 0).is_empty());
        assert!(lookup(&[0], 9).is_empty());
        assert_eq!(lookup(&[99, 3], 0)[0].eng, "D");
    }

    #[test]
    #[ignore = "requires WORDSHK_TEST_DB pointing to an extracted 3.5.0+35 dictionary"]
    fn missing_group_does_not_abort_or_replace_the_requested_entry() {
        let dict = SqliteDb::new(&std::env::var("WORDSHK_TEST_DB").unwrap());
        assert!(entry_group_json(&dict, u32::MAX).is_empty());
        let group = entry_group_json(&dict, 92338);
        assert!(group.iter().any(|json| {
            let entry: serde_json::Value = serde_json::from_str(json).unwrap();
            entry["id"] == 92338
        }));
    }

    #[test]
    #[ignore = "requires WORDSHK_TEST_DB pointing to an extracted 3.5.0+35 dictionary"]
    fn search_shipped_dictionary() {
        let dict = SqliteDb::new(&std::env::var("WORDSHK_TEST_DB").unwrap());
        for (script, expected) in [
            (Script::Traditional, "多謝夾盛惠"),
            (Script::Simplified, "多谢夹盛惠"),
        ] {
            let mut ranks = search::combined_search(&dict, "小明", script, Romanization::Jyutping);
            let (_, hits) = mandarin_variant_ranks_to_results(
                &mut ranks.mandarin_variant,
                &dict,
                script,
                Romanization::Jyutping,
                100,
            );
            let hit = hits.iter().find(|r| r.id == 92338).unwrap();
            assert!(hit.yue.contains(expected));
            assert!(hit.eng.contains("Mr. Chan"));
        }
    }
}
