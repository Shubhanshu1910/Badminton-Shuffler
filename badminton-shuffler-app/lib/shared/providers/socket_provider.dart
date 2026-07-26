import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/socket_service.dart';

final socketServiceProvider = Provider<SocketService>(
  (ref) => SocketService.instance,
);
