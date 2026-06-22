import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/platform_model.dart';
import '../models/contact_model.dart';
import '../models/feature_model.dart';

class FirebaseService extends ChangeNotifier {
  FirebaseFirestore? _firestore;
  
  FirebaseService() {
    _initializeFirestore();
  }
  
  void _initializeFirestore() {
    try {
      // Check if Firebase is initialized
      if (Firebase.apps.isNotEmpty) {
        _firestore = FirebaseFirestore.instance;
        debugPrint('✅ FirebaseService: Firestore initialized');
      } else {
        debugPrint('⚠️ FirebaseService: Firebase not initialized');
      }
    } catch (e) {
      debugPrint('❌ FirebaseService: Error initializing Firestore: $e');
      _firestore = null;
    }
  }
  
  bool get isFirebaseAvailable => _firestore != null;
  
  FirebaseFirestore get _firestoreInstance {
    if (_firestore == null) {
      throw Exception('Firebase is not configured. Please see FIREBASE_SETUP.md');
    }
    return _firestore!;
  }

  // ========== PLATFORMS ==========
  
  Stream<List<PlatformModel>> getPlatformsStream() {
    if (!isFirebaseAvailable) {
      return Stream.value(<PlatformModel>[]);
    }
    
    try {
      return _firestoreInstance
          .collection('platforms')
          .orderBy('name')
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => PlatformModel.fromMap(
                  doc.data() as Map<String, dynamic>, doc.id))
              .toList())
          .handleError((error) {
        debugPrint('Error getting platforms: $error');
        return <PlatformModel>[];
      });
    } catch (e) {
      debugPrint('Firebase not initialized: $e');
      return Stream.value(<PlatformModel>[]);
    }
  }

  Future<List<PlatformModel>> getPlatforms() async {
    if (!isFirebaseAvailable) {
      return [];
    }
    
    try {
      final snapshot = await _firestoreInstance.collection('platforms').orderBy('name').get();
      return snapshot.docs
          .map((doc) => PlatformModel.fromMap(
              doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error getting platforms: $e');
      return [];
    }
  }

  Future<String> addPlatform(PlatformModel platform) async {
    if (!isFirebaseAvailable) {
      throw 'Firebase is not configured. Please see FIREBASE_SETUP.md for setup instructions.';
    }
    
    try {
      final docRef = await _firestoreInstance.collection('platforms').add(platform.toMap());
      return docRef.id;
    } catch (e) {
      debugPrint('Error adding platform: $e');
      throw 'Failed to add platform. Please check Firebase configuration.';
    }
  }

  Future<void> updatePlatform(String id, PlatformModel platform) async {
    if (!isFirebaseAvailable) {
      throw 'Firebase is not configured. Please see FIREBASE_SETUP.md for setup instructions.';
    }
    
    try {
      await _firestoreInstance
          .collection('platforms')
          .doc(id)
          .update(platform.copyWith(updatedAt: DateTime.now()).toMap());
    } catch (e) {
      debugPrint('Error updating platform: $e');
      throw 'Failed to update platform. Please check Firebase configuration.';
    }
  }

  Future<void> deletePlatform(String id) async {
    if (!isFirebaseAvailable) {
      throw 'Firebase is not configured. Please see FIREBASE_SETUP.md for setup instructions.';
    }
    
    try {
      // Delete all contacts for this platform first
      final contacts = await _firestoreInstance
          .collection('contacts')
          .where('platformId', isEqualTo: id)
          .get();
      
      for (var doc in contacts.docs) {
        await doc.reference.delete();
      }
      
      // Delete the platform
      await _firestoreInstance.collection('platforms').doc(id).delete();
    } catch (e) {
      debugPrint('Error deleting platform: $e');
      throw 'Failed to delete platform. Please check Firebase configuration.';
    }
  }

  // ========== CONTACTS ==========

  Stream<List<ContactModel>> getContactsStream({String? platformId}) {
    if (!isFirebaseAvailable) {
      return Stream.value(<ContactModel>[]);
    }
    
    try {
      Query<Map<String, dynamic>> query =
          _firestoreInstance.collection('contacts').orderBy('name');
      
      if (platformId != null) {
        query = query.where('platformId', isEqualTo: platformId);
      }
      
      return query.snapshots().map((snapshot) => snapshot.docs
          .map((doc) => ContactModel.fromMap(
              doc.data() as Map<String, dynamic>, doc.id))
          .toList())
          .handleError((error) {
        debugPrint('Error getting contacts: $error');
        return <ContactModel>[];
      });
    } catch (e) {
      debugPrint('Firebase not initialized: $e');
      return Stream.value(<ContactModel>[]);
    }
  }

  Future<List<ContactModel>> getContacts({String? platformId}) async {
    if (!isFirebaseAvailable) {
      return [];
    }
    
    try {
      Query<Map<String, dynamic>> query =
          _firestoreInstance.collection('contacts').orderBy('name');
      
      if (platformId != null) {
        query = query.where('platformId', isEqualTo: platformId);
      }
      
      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => ContactModel.fromMap(
              doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error getting contacts: $e');
      return [];
    }
  }

  Future<String> addContact(ContactModel contact) async {
    if (!isFirebaseAvailable) {
      throw 'Firebase is not configured. Please see FIREBASE_SETUP.md for setup instructions.';
    }
    
    try {
      final docRef = await _firestoreInstance.collection('contacts').add(contact.toMap());
      return docRef.id;
    } catch (e) {
      debugPrint('Error adding contact: $e');
      throw 'Failed to add contact. Please check Firebase configuration.';
    }
  }

  Future<void> updateContact(String id, ContactModel contact) async {
    if (!isFirebaseAvailable) {
      throw 'Firebase is not configured. Please see FIREBASE_SETUP.md for setup instructions.';
    }
    
    try {
      await _firestoreInstance
          .collection('contacts')
          .doc(id)
          .update(contact.copyWith(updatedAt: DateTime.now()).toMap());
    } catch (e) {
      debugPrint('Error updating contact: $e');
      throw 'Failed to update contact. Please check Firebase configuration.';
    }
  }

  Future<void> deleteContact(String id) async {
    if (!isFirebaseAvailable) {
      throw 'Firebase is not configured. Please see FIREBASE_SETUP.md for setup instructions.';
    }
    
    try {
      await _firestoreInstance.collection('contacts').doc(id).delete();
    } catch (e) {
      debugPrint('Error deleting contact: $e');
      throw 'Failed to delete contact. Please check Firebase configuration.';
    }
  }

  Future<void> bulkAddContacts(List<ContactModel> contacts) async {
    if (!isFirebaseAvailable) {
      throw 'Firebase is not configured. Please see FIREBASE_SETUP.md for setup instructions.';
    }
    
    try {
      final batch = _firestoreInstance.batch();
      
      for (var contact in contacts) {
        final docRef = _firestoreInstance.collection('contacts').doc();
        batch.set(docRef, contact.toMap());
      }
      
      await batch.commit();
    } catch (e) {
      debugPrint('Error bulk adding contacts: $e');
      throw 'Failed to add contacts. Please check Firebase configuration.';
    }
  }

  // ========== FEATURES ==========

  Stream<List<FeatureModel>> getFeaturesStream() {
    if (!isFirebaseAvailable) {
      return Stream.value(<FeatureModel>[]);
    }
    
    try {
      return _firestoreInstance
          .collection('features')
          .orderBy('name')
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => FeatureModel.fromMap(
                  doc.data() as Map<String, dynamic>, doc.id))
              .toList())
          .handleError((error) {
        debugPrint('Error getting features: $error');
        return <FeatureModel>[];
      });
    } catch (e) {
      debugPrint('Firebase not initialized: $e');
      return Stream.value(<FeatureModel>[]);
    }
  }

  Future<List<FeatureModel>> getFeatures() async {
    if (!isFirebaseAvailable) {
      return [];
    }
    
    try {
      final snapshot = await _firestoreInstance.collection('features').orderBy('name').get();
      return snapshot.docs
          .map((doc) => FeatureModel.fromMap(
              doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error getting features: $e');
      return [];
    }
  }

  Future<String> addFeature(FeatureModel feature) async {
    if (!isFirebaseAvailable) {
      throw 'Firebase is not configured. Please see FIREBASE_SETUP.md for setup instructions.';
    }
    
    try {
      final docRef = await _firestoreInstance.collection('features').add(feature.toMap());
      return docRef.id;
    } catch (e) {
      debugPrint('Error adding feature: $e');
      throw 'Failed to add feature. Please check Firebase configuration.';
    }
  }

  Future<void> updateFeature(String id, FeatureModel feature) async {
    if (!isFirebaseAvailable) {
      throw 'Firebase is not configured. Please see FIREBASE_SETUP.md for setup instructions.';
    }
    
    try {
      await _firestoreInstance
          .collection('features')
          .doc(id)
          .update(feature.copyWith(updatedAt: DateTime.now()).toMap());
    } catch (e) {
      debugPrint('Error updating feature: $e');
      throw 'Failed to update feature. Please check Firebase configuration.';
    }
  }

  Future<void> deleteFeature(String id) async {
    if (!isFirebaseAvailable) {
      throw 'Firebase is not configured. Please see FIREBASE_SETUP.md for setup instructions.';
    }
    
    try {
      await _firestoreInstance.collection('features').doc(id).delete();
    } catch (e) {
      debugPrint('Error deleting feature: $e');
      throw 'Failed to delete feature. Please check Firebase configuration.';
    }
  }

  // ========== ANALYTICS ==========

  Future<Map<String, dynamic>> getAnalytics() async {
    if (!isFirebaseAvailable) {
      return {
        'platformCount': 0,
        'contactCount': 0,
        'messageCount': 0,
        'contactsByPlatform': <String, int>{},
        'messagesByPlatform': <String, int>{},
      };
    }
    
    try {
      final platformsSnapshot = await _firestoreInstance.collection('platforms').get();
      final contactsSnapshot = await _firestoreInstance.collection('contacts').get();
      // Store message analytics in a top-level collection: `analytics_messages`
      // (Firestore doesn't support collection().collection(); sub-collections require a document)
      final messagesSnapshot =
          await _firestoreInstance.collection('analytics_messages').get();
      
      final platformCount = platformsSnapshot.docs.length;
      final contactCount = contactsSnapshot.docs.length;
      final messageCount = messagesSnapshot.docs.length;
      
      // Count contacts per platform
      final contactsByPlatform = <String, int>{};
      for (var contact in contactsSnapshot.docs) {
        final data = contact.data() as Map<String, dynamic>;
        final platformId = data['platformId'] ?? '';
        contactsByPlatform[platformId] = (contactsByPlatform[platformId] ?? 0) + 1;
      }
      
      // Count messages per platform
      final messagesByPlatform = <String, int>{};
      for (var message in messagesSnapshot.docs) {
        final data = message.data() as Map<String, dynamic>;
        final platformId = data['platformId'] ?? '';
        messagesByPlatform[platformId] = (messagesByPlatform[platformId] ?? 0) + 1;
      }
      
      return {
        'platformCount': platformCount,
        'contactCount': contactCount,
        'messageCount': messageCount,
        'contactsByPlatform': contactsByPlatform,
        'messagesByPlatform': messagesByPlatform,
      };
    } catch (e) {
      debugPrint('Error getting analytics: $e');
      return {
        'platformCount': 0,
        'contactCount': 0,
        'messageCount': 0,
        'contactsByPlatform': <String, int>{},
        'messagesByPlatform': <String, int>{},
      };
    }
  }
}
