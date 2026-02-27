import '../models/inventory_item.dart';
import 'firestore_helper.dart';

class FirestoreInventoryService {
  static Future<List<InventoryItem>> searchInventory(String query) async {
    final companyRef = await FirestoreHelper.companyRef();
    final itemsCol = companyRef.collection('inventory');

    // Simple search assuming 'name' starts with query (or simple fetch all for POC)
    // Firestore lacks wildcards, so we do a general query and filter client side
    // Or just fetch the top N available parts.

    final snap = await itemsCol
        .where('stockQuantity', isGreaterThan: 0)
        .limit(50)
        .get();

    final queryLower = query.toLowerCase();

    return snap.docs
        .map((doc) => InventoryItem.fromMap(doc.data(), doc.id))
        .where(
          (item) =>
              item.name.toLowerCase().contains(queryLower) ||
              (item.code?.toLowerCase().contains(queryLower) ?? false),
        )
        .toList();
  }

  static Future<InventoryItem?> getItemById(String itemId) async {
    final companyRef = await FirestoreHelper.companyRef();
    final itemDoc = await companyRef.collection('inventory').doc(itemId).get();

    if (!itemDoc.exists) return null;
    return InventoryItem.fromMap(itemDoc.data()!, itemDoc.id);
  }
}
