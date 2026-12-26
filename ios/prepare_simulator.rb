# Run once after flutter clean, only for Apple Silicon simulator development.
# Use the simulator slices packaged for the newer Flutter ML Kit wrapper.
# The device build always links the original CocoaPods libraries.
require 'digest'
require 'fileutils'
require 'tmpdir'

# https://github.com/d-date/google-mlkit-swiftpm/blob/9.0.3/Package.swift
checksums = {
  'MLImage' => '9e206e2b1a7bd5e5c788fa3221616e61f8e9c1c1d0c12b9e81f20a24f3732103',
  'MLKitCommon' => '87456955b5a61d2f8a68a12290d77a00ab1b679dfb0192785b94e53a0f8d0a3d',
  'MLKitVision' => '408a454ced451696ca2c98479c2db12d284b404a5d7daeeeffc6ac1dfb28942e',
  'MLKitDigitalInkRecognition' => '03558dade9ced0ca85e65d5134ebd2b37df4bbc22ba45e2703672b854c9d8e39',
  'MLKitMDD' => '89842f863a85470ae77d8bcfc944d1635ecf1e45e49d34a4901a62a57811d703',
}.freeze
base = 'https://github.com/d-date/google-mlkit-swiftpm/releases/download/9.0.3'
dest = File.join(__dir__, 'Flutter', 'ephemeral', 'MLKitSimulator')
FileUtils.mkdir_p(dest)
Dir.mktmpdir do |tmp|
  checksums.each do |name, checksum|
    file = "#{name}.xcframework.zip"
    archive = File.join(ENV.fetch('MLKIT_ARCHIVE_CACHE', tmp), file)
    unless File.file?(archive)
      system('curl', '-fLsS', '--retry', '3', '-o', archive, "#{base}/#{file}") or abort "Download failed for #{name}"
    end
    abort "Checksum mismatch for #{name}" unless Digest::SHA256.file(archive).hexdigest == checksum
    path = "#{name}.xcframework/ios-arm64_x86_64-simulator/#{name}.framework"
    system('unzip', '-q', archive, "#{path}/*", '-d', tmp) or abort "Missing simulator slice for #{name}"
    FileUtils.cp_r(File.join(tmp, path), dest)
  end
end
puts 'Simulator frameworks ready. Run pod install from ios before building.'
