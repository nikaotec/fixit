# Phase 3-01: Data Layer — Summary

**Plan:** 03-01  
**Phase:** 3 - Data Layer  
**Status:** ✓ Complete

---

## What Was Built

1. **QuotationMapper** — `lib/data/mappers/quotation_mapper.dart`
   - fromMap/toMap for QuotationEntity ↔ Firestore
   - Handles items, labor, timestamps

2. **EquipmentMapper** — `lib/data/mappers/equipment_mapper.dart`
   - fromMap/toMap for EquipmentEntity ↔ Firestore
   - Geolocation, clientId mapping

3. **FirestoreQuotationRepository** — `lib/data/repositories/firestore_quotation_repository.dart`
   - Implements QuotationRepository interface
   - CRUD + getByOrderId, getByStatus, getDraftByOrderId

4. **FirestoreEquipmentRepository** — `lib/data/repositories/firestore_equipment_repository.dart`
   - Implements EquipmentRepository interface
   - CRUD + getByClientId, searchByCode, searchByName

5. **DI Registration** — `lib/core/di/injection.dart`
   - All 5 repositories registered with get_it
   - Lazy singletons for all implementations

---

## Files Created/Modified

- `lib/data/mappers/quotation_mapper.dart` (new)
- `lib/data/mappers/equipment_mapper.dart` (updated)
- `lib/data/repositories/firestore_quotation_repository.dart` (new)
- `lib/data/repositories/firestore_equipment_repository.dart` (new)
- `lib/core/di/injection.dart` (updated)
- `lib/domain/domain.dart` (updated exports)

---

## Notes

- Repositories use company-based collection path: `companies/{companyId}/...`
- Type casting with helper function for Firestore data()
- All repositories compile: No issues

---

## Self-Check: ✓ PASSED

- All repositories implement domain interfaces
- Mappers convert entity ↔ Firestore documents
- DI registration complete
- Compilation passes