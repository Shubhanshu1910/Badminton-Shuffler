import 'package:dio/dio.dart';

String friendlyErrorMessage(Object error) {
  if (error is DioException) {
    final response = error.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    String? serverMessage;
    if (data is Map) {
      serverMessage = data['message']?.toString();
      if (serverMessage == null && data['error'] is Map) {
        serverMessage = (data['error'] as Map)['message']?.toString();
      }
    } else if (data is String && data.isNotEmpty) {
      serverMessage = data;
    }

    if (serverMessage != null && serverMessage.isNotEmpty) {
      return serverMessage;
    }

    switch (statusCode) {
      case 400:
        return 'Invalid request. Please check your input.';
      case 401:
        return 'You are not authorized to perform this action.';
      case 404:
        return 'The requested resource was not found.';
      case 409:
        return 'This action conflicts with the current state.';
      case 500:
        return 'Server error. Please try again later.';
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Connection timed out. Check your network.';
      case DioExceptionType.connectionError:
        return 'Unable to connect to the server.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  return error.toString().replaceFirst('Exception: ', '');
}
