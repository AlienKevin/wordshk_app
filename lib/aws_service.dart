import 'package:aws_cognito_identity_api/cognito-identity-2014-06-30.dart';
import 'package:aws_sqs_api/sqs-2012-11-05.dart';

class AwsService {
  static const String identityPoolId =
      "ap-southeast-1:927c2cdb-f6dc-4e4e-9bc1-7b5e83f1d795";
  static const String region = "ap-southeast-1";
  static const String queueUrl =
      "https://sqs.ap-southeast-1.amazonaws.com/999404134598/wordshk";

  Future<SQS?> getSQSClient(bool Function() permitted) async {
    // Initialize Cognito Identity client
    final cognitoIdentity = CognitoIdentity(region: region);

    // Get credentials
    late final AwsClientCredentials credentials;
    try {
      final getIdResponse = await cognitoIdentity.getId(
        identityPoolId: identityPoolId,
      );
      if (!permitted() || getIdResponse.identityId == null) {
        return null;
      }

      final response = await cognitoIdentity.getCredentialsForIdentity(
        identityId: getIdResponse.identityId!,
        // Additional parameters if needed
      );
      if (response.credentials == null ||
          response.credentials?.accessKeyId == null ||
          response.credentials?.secretKey == null) {
        return null;
      } else {
        credentials = AwsClientCredentials(
          accessKey: response.credentials!.accessKeyId!,
          secretKey: response.credentials!.secretKey!,
          sessionToken: response.credentials!.sessionToken,
        );
      }
    } catch (_) {
      return null;
    } finally {
      cognitoIdentity.close();
    }

    // Create SQS client with the obtained credentials
    final sqs = SQS(region: region, credentials: credentials);

    return sqs;
  }

  Future<bool> sendMessage(
    String messageBody, {
    required bool Function() permitted,
  }) async {
    if (!permitted()) return false;
    final sqs = await getSQSClient(permitted);

    if (sqs == null) return false;

    try {
      if (!permitted()) return false;
      final response = await sqs.sendMessage(
        queueUrl: queueUrl,
        messageBody: messageBody,
      );
      if (response.messageId == null) {
        return false;
      }

      return true;
    } catch (_) {
      return false;
    } finally {
      sqs.close();
    }
  }
}
