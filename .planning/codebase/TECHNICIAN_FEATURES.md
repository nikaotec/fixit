# Technician Features Analysis

**Analysis Date:** 2026-05-26

## Executive Summary

This document analyzes the current implementation status of technician-related features in the FixIt Flutter codebase, specifically focusing on:

1. Technician search by email
2. Technician favoriting functionality
3. Technician assignment UI for service orders

**Key Finding:** Partial implementation exists, but critical UI components for technician search and selection are missing from the service order assignment flow.

---

## 1. Technician Search by Email

### Current Implementation Status

#### ✅ Backend/Repository Layer - IMPLEMENTED

**File:** `lib/data/repositories/firestore_technician_repository.dart`
- Line 89-94: `getByEmail(String email)` method exists
- Queries Firestore collection `users` filtered by email
- Returns single `TechnicianEntity` or null

**File:** `lib/domain/repositories/technician_repository.dart`
- Line 15: Interface method declared
- Contract for email-based technician lookup

#### ✅ Service Layer - IMPLEMENTED

**File:** `lib/services/firestore_technician_service.dart`
- Line 20-38: `search({required String query})` method exists
- Performs global search across all users in `users` collection
- Filters by name (contains) or email (exact match)
- Returns `List<Technician>` (legacy model, not `TechnicianEntity`)

#### ❌ Use Case Layer - MISSING

**Missing:** No dedicated `SearchTechniciansUseCase` or `GetTechnicianByEmailUseCase`

**Impact:** No clean architectural pattern for searching technicians by email in the domain layer.

#### ❌ UI Layer - MISSING

**Missing:** No dedicated search screen or dialog for technician selection by email

**Current Behavior:**
- `TechniciansScreen` (`lib/screens/technicians_screen.dart`) provides global search
- Search is available in the technicians list screen only
- No inline search in service order assignment flow

---

## 2. Technician Favoriting Functionality

### Current Implementation Status

#### ✅ Model Layer - IMPLEMENTED

**File:** `lib/domain/entities/technician/technician_entity.dart`
- Line 15: `List<TechnicianId> favoriteTechnicians` field exists
- Line 27: Default value is empty list
- Line 42: `favoriteTechnicians` parameter in `copyWith()`

**File:** `lib/models/technician.dart`
- Line 14: `bool isFavorite` field exists
- Line 30: Default value is `false`

#### ✅ Provider Layer - IMPLEMENTED

**File:** `lib/providers/user_provider.dart`
- Line 31: `_favoriteTechnicianUids = []` stores favorite technician UIDs
- Line 40: `favoriteTechnicianUids` getter
- Line 42-44: `isTechnicianFavorite(String technicianUid)` method
- Line 325-350: `toggleFavoriteTechnician(String technicianUid)` method
  - Updates local state
  - Updates Firestore `users/{uid}` document with `favoriteTechnicianUids` array
  - Updates SharedPreferences cache

#### ✅ Service Layer - IMPLEMENTED

**File:** `lib/services/firestore_technician_service.dart`
- Line 40-44: `getFavorites()` returns `Set<String>` of favorite IDs
- Line 59-76: `setFavorite({technicianId, isFavorite})` toggles favorites
- Line 80-113: Local cache helpers (`_favoritesKey`, `_favoritesCacheKey`)
- Line 83-96: `loadCachedFavorites()` loads from SharedPreferences
- Line 98-102: `saveCachedFavorites()` persists favorites

#### ✅ UI Layer - IMPLEMENTED

**File:** `lib/screens/technicians_screen.dart`
- Line 34-56: State management for favorites
- Line 259-271: `_buildFavoritesList()` constructs filtered list
- Line 421-431: `_toggleFavorite()` handles favorite toggle
- Line 566-576: Star icon button in technician card
- Line 569-576: Visual feedback for favorite state

**File:** `lib/screens/create_service_order_screen.dart`
- Line 515: `favoriteIds = userProvider.favoriteTechnicianUids.toSet()`
- Line 1059: `favoriteIds` used in technician selection
- Line 1138-1168: `_buildTechnicianFilters()` with "Favorites" filter
- Line 1170-1186: `_getFilteredTechnicians()` and `_buildFavoritesList()`
- Line 1279-1317: `_buildTechnicianItems()` includes favorites filtering

---

## 3. Technician Assignment UI for Service Orders

### Current Implementation Status

#### ✅ Assignment Backend - IMPLEMENTED

**File:** `lib/services/firestore_order_service.dart`
- Line 234-253: `assignTechnician()` method
  - Updates `responsavel`, `responsavelId` fields
  - Sets status to `ATRIBUIDA`
  - Creates audit event in `events` subcollection

**File:** `lib/domain/entities/order/order_entity.dart`
- Line 113: `technicianId` field exists
- Line 178: `technicianId` parameter in `copyWith()`

#### ✅ Assignment UI in Create Order - PARTIALLY IMPLEMENTED

**File:** `lib/screens/create_service_order_screen.dart`

**What EXISTS:**
- Line 1057-1135: `_buildTechnicianSelection()` method
  - Line 1064-1097: Quick favorite technician selection (horizontal list)
  - Line 1098-1132: Dropdown for technician selection
  - Line 1138-1168: Filter chips ("All", "Favorites")
  - Line 1279-1317: Dropdown items include "Me" and favorite technicians

**What IS MISSING:**
- **Search technician button** - No UI element to open search screen
- **Search by email** - No direct email input field in assignment UI
- **Real-time search** - No search-as-you-type in assignment dialog

**Current Assignment Flow:**
```
1. User opens create order screen
2. User sees quick favorite technicians list (if favorites exist)
3. User selects from dropdown (includes favorites + all technicians)
4. User can filter favorites with chips
5. NO option to search for technicians by email/name inline
```

#### ❌ Assignment UI in Order Details - MISSING

**File:** `lib/screens/order_details_screen.dart`

**Current State:**
- Line 105: `_buildTechnicianCard()` exists
- Displays assigned technician info
- NO "Reassign" button or technician selection dialog

**Missing Components:**
- Reassignment UI in order details screen
- Technician selection dialog for reassignment
- Search functionality in reassignment flow

---

## 4. File Paths Summary

### Core Technician Files

| File | Purpose | Status |
|------|---------|--------|
| `lib/domain/entities/technician/technician_entity.dart` | Domain model | ✅ Complete |
| `lib/models/technician.dart` | Legacy model (UI layer) | ✅ Complete |
| `lib/domain/repositories/technician_repository.dart` | Repository interface | ✅ Complete |
| `lib/data/repositories/firestore_technician_repository.dart` | Firestore implementation | ✅ Complete |
| `lib/data/mappers/technician_mapper.dart` | Entity ↔ Map mapper | ✅ Complete |
| `lib/providers/user_provider.dart` | Favorite management | ✅ Complete |
| `lib/services/firestore_technician_service.dart` | Service layer | ✅ Complete |

### UI Screens

| File | Purpose | Status |
|------|---------|--------|
| `lib/screens/technicians_screen.dart` | Technician list with search | ✅ Complete |
| `lib/screens/technician_profile_screen.dart` | Technician profile view | ✅ Exists |
| `lib/screens/create_service_order_screen.dart` | Order creation UI | ⚠️ Partial |
| `lib/screens/order_details_screen.dart` | Order details view | ⚠️ Incomplete |

### Missing Files

| Missing Component | Suggested Location | Priority |
|-------------------|-------------------|----------|
| `SearchTechniciansUseCase` | `lib/domain/usecases/technician/` | High |
| `GetTechnicianByEmailUseCase` | `lib/domain/usecases/technician/` | Medium |
| `GetFavoritesTechniciansUseCase` | `lib/domain/usecases/technician/` | Low |
| `TechnicianSearchScreen` | `lib/screens/technician_search_screen.dart` | High |
| `TechnicianSelectionDialog` | `lib/widgets/technician_selection_dialog.dart` | High |
| Reassignment UI in order details | `lib/screens/order_details_screen.dart` | Medium |

---

## 5. Existing Patterns for Technician Selection

### Pattern 1: Favorite-Based Selection (Existing)

**File:** `lib/screens/create_service_order_screen.dart` lines 1064-1097

```dart
// Quick assign favorites in horizontal list
SizedBox(
  height: 70,
  child: ListView(
    scrollDirection: Axis.horizontal,
    children: [
      // Quick Assign to Me
      _buildQuickTechAvatar(...),
      ..._getFilteredTechnicians(favoriteIds)
          .where((t) => t.isFavorite)
          .map((tech) => _buildQuickTechAvatar(...)),
    ],
  ),
),
```

**Characteristics:**
- Horizontal scrollable list
- Shows "Me" as first option
- Filters to favorites only
- Avatar-based selection

### Pattern 2: Dropdown Selection (Existing)

**File:** `lib/screens/create_service_order_screen.dart` lines 1098-1132

```dart
NeumorphicContainer(
  child: DropdownButtonHideUnderline(
    child: DropdownButton<String>(
      value: _selectedTechnicianId,
      hint: Row(...),
      items: _buildTechnicianItems(favoriteIds),
      onChanged: (value) {
        setState(() => _selectedTechnicianId = value);
      },
    ),
  ),
),
```

**Characteristics:**
- Dropdown with "Do not assign now" option
- Includes "Me" option
- Favorites filtered by current filter state

### Pattern 3: Favorite Filter (Existing)

**File:** `lib/screens/create_service_order_screen.dart` lines 1138-1168

```dart
List<DropdownMenuItem<String>> _buildTechnicianItems(Set<String> favoriteIds) {
  final techniciansToDisplay = _technicianFilter == 'favorites'
      ? _buildFavoritesList(favoriteIds)
      : _technicians;
  // ... build items
}
```

**Characteristics:**
- ChoiceChip filter ("All", "Favorites")
- Filter affects both quick list and dropdown
- Favorites appear first in sorted lists

---

## 6. Recommendations for Missing Features

### Priority 1: Search Technician Button in Assignment UI

**Location:** `lib/screens/create_service_order_screen.dart`

**Implementation:**
```dart
// Add search button in _buildTechnicianSelection()
Row(
  children: [
    Expanded(
      child: NeumorphicButton(
        onPressed: () => _openTechnicianSearch(),
        icon: Icons.search,
        text: l10n.searchTechnicians,
      ),
    ),
    // ... existing dropdown
  ],
),
```

**Navigation:**
```dart
// Add route in main.dart
GoRoute(
  path: '/technician-search',
  builder: (context, state) => const TechnicianSearchScreen(),
),
```

### Priority 2: Technician Search Screen

**Location:** `lib/screens/technician_search_screen.dart` (NEW)

**Features:**
- Search bar with email/name filtering
- Results list with favorite toggle
- Select technician to return to calling screen
- Use existing `FirestoreTechnicianService.search()`

### Priority 3: Reassignment UI in Order Details

**Location:** `lib/screens/order_details_screen.dart`

**Implementation:**
```dart
// Add reassign button in _buildTechnicianCard()
NeumorphicButton(
  onPressed: _showReassignDialog,
  color: AppColors.primary,
  child: Text(l10n.reassign),
),
```

**Dialog:** Use existing `TechnicianSelectionDialog` pattern

### Priority 4: Use Case Layer

**Location:** `lib/domain/usecases/technician/` (NEW)

**Files to Create:**
1. `search_technicians_usecase.dart`
2. `get_technician_by_email_usecase.dart`
3. `get_favorites_technicians_usecase.dart`

**Pattern:**
```dart
class SearchTechniciansParams {
  final String query;
  const SearchTechniciansParams({required this.query});
}

class SearchTechniciansUseCase implements UseCase<List<TechnicianEntity>, SearchTechniciansParams> {
  final TechnicianRepository repository;
  
  @override
  Future<Either<Failure, List<TechnicianEntity>>> call(params) async {
    // Use repository search methods
  }
}
```

---

## 7. Implementation Strategy (Clean Architecture + TDD)

### Phase 1: Use Case Layer (TDD First)

1. **Write tests** for `SearchTechniciansUseCase`
2. **Implement** use case with mock repository
3. **Write tests** for `GetTechnicianByEmailUseCase`
4. **Implement** use case

### Phase 2: Repository Layer (If Needed)

1. **Verify** `firestore_technician_repository.dart` has all methods
2. **Add** missing query methods if needed
3. **Write tests** for repository methods

### Phase 3: UI Layer

1. **Create** `TechnicianSearchScreen` with mock data
2. **Connect** to use case layer
3. **Add** search button to assignment UI
4. **Implement** reassignment dialog in order details

### Phase 4: Integration

1. **Wire** navigation in router
2. **Test** full flow: Create Order → Search → Select → Assign
3. **Test** reassignment flow: Order Details → Reassign → Select

---

## 8. Code Reuse Opportunities

### Reusable Components

1. **TechnicianCard Widget** - Already exists in `technicians_screen.dart`
   - Can be extracted to `lib/widgets/technician_card.dart`
   - Reuse in search results and selection dialog

2. **TechnicianAvatar Widget** - Already exists (`_buildQuickTechAvatar`)
   - Already in `create_service_order_screen.dart`
   - Can be extracted to shared widget

3. **Favorite Toggle Logic** - Already in `UserProvider`
   - Reuse same method in all screens

### Shared Patterns

1. **Search Results Pattern** - Use same UI pattern in:
   - Technicians screen
   - Technician search screen
   - Technician selection dialog

2. **Favorite Filter Pattern** - Use same filter chips in:
   - Technicians screen
   - Technician search screen
   - Assignment UI

---

## 9. Testing Strategy

### Unit Tests

1. **Use Cases:**
   - `SearchTechniciansUseCase_test.dart`
   - `GetTechnicianByEmailUseCase_test.dart`
   - `ToggleFavoriteTechnicianUseCase_test.dart`

2. **Repositories:**
   - `FirestoreTechnicianRepository_test.dart`
   - Mock `FirebaseFirestore` and `FirebaseAuth`

3. **Mappers:**
   - `TechnicianMapper_test.dart`
   - Test `fromMap()` and `toMap()` conversions

### Widget Tests

1. **TechniciansScreen_test.dart**
2. **TechnicianCard_test.dart**
3. **TechnicianSearchScreen_test.dart** (new)
4. **TechnicianSelectionDialog_test.dart** (new)

### Integration Tests

1. **Create Order Flow** - End-to-end test
2. **Assign Technician Flow** - End-to-end test
3. **Favorite Technician Flow** - End-to-end test

---

## 10. Security Considerations

### Firestore Rules

**Current:** User can only access their own `users/{uid}` document

**Recommendation:** Add security rule for `favoriteTechnicianUids`:
```
allow update: if request.auth.uid == resource.id;
```

### Data Access

**Current:** `FirestoreTechnicianService.search()` queries `users` collection directly

**Risk:** May expose users not in same company

**Recommendation:** Filter by `companyId` in search method

---

## Conclusion

**Technician favoriting is fully implemented** and working correctly.

**Technician search exists** but is only accessible in the dedicated technicians screen, not in the service order assignment flow.

**Critical Missing Components:**
1. Search button in assignment UI
2. Dedicated search screen for technicians
3. Reassignment UI in order details
4. Use case layer for technician operations

**Implementation Priority:**
1. Search button in assignment UI (high impact, low effort)
2. Technician search screen (enables email search)
3. Reassignment UI (completes assignment flow)
4. Use case layer (architectural completeness)

All missing features can be implemented using existing patterns and code reuse without breaking current functionality.
