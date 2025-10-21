import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class LoginHistoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Registra un inicio de sesión exitoso en el historial
  Future<void> registerLogin({
    required String userId,
    required String userEmail,
    required String userName,
  }) async {
    try {
      // Obtener información del dispositivo/plataforma
      String platform = _getPlatform();
      String deviceInfo = await _getDeviceInfo();
      String ipAddress = await _getIPAddress();

      await _firestore.collection('session_history').add({
        'userId': userId,
        'userEmail': userEmail,
        'userName': userName,
        'loginDate': FieldValue.serverTimestamp(),
        'ipAddress': ipAddress,
        'deviceInfo': deviceInfo,
        'platform': platform,
      });
    } catch (e) {
      print('Error al registrar historial de sesión: $e');
    }
  }

  /// Obtiene el historial de inicios de sesión de un usuario específico
  Stream<QuerySnapshot> getUserLoginHistory(String userId) {
    return _firestore
        .collection('session_history')
        .where('userId', isEqualTo: userId)
        .orderBy('loginDate', descending: true)
        .snapshots();
  }

  /// Obtiene todo el historial de inicios de sesión (para admin)
  Stream<QuerySnapshot> getAllLoginHistory() {
    return _firestore
        .collection('session_history')
        .orderBy('loginDate', descending: true)
        .limit(100)
        .snapshots();
  }

  /// Obtiene la plataforma actual
  String _getPlatform() {
    if (kIsWeb) {
      return 'Web';
    } else {
      if (Platform.isAndroid) {
        return 'Android';
      } else if (Platform.isIOS) {
        return 'iOS';
      } else if (Platform.isWindows) {
        return 'Windows';
      } else if (Platform.isMacOS) {
        return 'MacOS';
      } else if (Platform.isLinux) {
        return 'Linux';
      } else {
        return 'Desconocido';
      }
    }
  }

  /// Obtiene información del dispositivo
  Future<String> _getDeviceInfo() async {
    try {
      if (kIsWeb) {
        return 'Navegador Web';
      } else {
        String platform = _getPlatform();
        return '$platform - Móvil';
      }
    } catch (e) {
      return 'Dispositivo no identificado';
    }
  }

  /// Simula la obtención de dirección IP
  /// Nota: En producción, esto debería obtenerse desde el backend
  Future<String> _getIPAddress() async {
    try {
      if (kIsWeb) {
        return 'Web - IP no disponible';
      } else {
        // En un entorno real, deberías obtener esto desde tu servidor
        // Por ahora, devolvemos un placeholder
        final interfaces = await NetworkInterface.list();
        if (interfaces.isNotEmpty) {
          for (var interface in interfaces) {
            for (var addr in interface.addresses) {
              if (addr.type == InternetAddressType.IPv4 && !addr.isLoopback) {
                return addr.address;
              }
            }
          }
        }
        return 'IP no disponible';
      }
    } catch (e) {
      return 'IP no disponible';
    }
  }

  /// Elimina registros antiguos (opcional, para mantener la base de datos limpia)
  Future<void> cleanOldRecords({int daysToKeep = 90}) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysToKeep));
      final snapshot = await _firestore
          .collection('session_history')
          .where('loginDate', isLessThan: Timestamp.fromDate(cutoffDate))
          .get();

      for (var doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      print('Error al limpiar registros antiguos: $e');
    }
  }
}
