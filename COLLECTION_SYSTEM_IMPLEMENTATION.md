# Shop Product Collections

This project supports shop-specific, three-level product collections without replacing the existing global product category system.

## User-defined structure

No collections are created automatically. Each shopkeeper starts with the single virtual `All` view and creates only the collection names and hierarchy that fit that shop.

The existing product `categoryId` is still used for global categories such as `Clothing & Garments`. Collections are an additional shop-owned organization layer.

## Firestore structure

Collections are stored below each shop:

```text
shops/{shopId}/productCollections/{collectionId}
```

A collection document contains:

```text
collectionId
shopId
name
parentCollectionId   // null for level 1
sortOrder
isActive
createdAt
updatedAt
```

The service allows at most three levels:

```text
level 1 -> level 2 -> level 3
```

Products optionally contain:

```text
collectionId         // level 1
subCollectionId      // level 2
thirdCollectionId    // level 3
```

All three fields are optional, so older and unclassified products remain compatible.

## Visual shopkeeper flow

The dashboard and My Products screens use cascading collection rows.

```text
All   [user collection]   [user collection]
      [user child]        [user child]
            [user child]  [user child]
```

- `All` is virtual and is never stored as a Firestore collection.
- `All` appears only once, at the main/root level.
- Nested levels do not add another `All`; tapping a parent circle returns the filter to that parent level.
- Collection names are displayed above their circles.
- The navigator replaces the old **All Products** heading on the shopkeeper dashboard.
- Selecting a level filters products at that depth.
- Selecting a parent reveals the next level.
- The dashboard/product collection strips are navigation-only; they never show a trailing `+` circle.
- New collections are created from **Collections Settings** using the explicit Create/Add child controls.
- Collection management uses the same three-level navigation.
- A level cannot be deleted while it has child collections or active products assigned to it.

## Customer-facing shop collections

The customer shop-details/dashboard page reads the same
`shops/{shopId}/productCollections` tree that the shopkeeper manages. The
customer view is read-only:

- one virtual `All` appears at the root;
- only shopkeeper-created collection circles are shown;
- there are no `+`, Settings, Create, Rename, or Delete controls;
- selecting a root collection reveals its children;
- selecting a child reveals the third row when it exists;
- the product grid is filtered by the selected path;
- root selection includes products in all descendants of that root, child
  selection includes its third-level descendants, and third-level selection
  is exact;
- collection changes stream from Firestore, so the customer sees the shop
  structure the shopkeeper has configured.

## Context-aware product creation

When the shopkeeper taps **Add Product** while already inside a collection, the current collection path is passed to the Add Product screen automatically.

The selected path is passed to the Add Product form automatically, whether it contains one, two, or three user-created levels.

The Add Product form still shows the path so the shopkeeper can change it if needed. After saving, the dashboard restores the same collection context.

## Adding products from All

Products may be created from `All` with no collection. In **My Products -> All**, each product has a folder-plus action. It opens a three-level selector and allows the shopkeeper to assign or reassign that existing product without recreating it.

Because `All` means every shop product, a product remains visible in All even after it is assigned to a collection.

## Security rules

Merge `firestore/product_collections.rules.patch` into the deployed Firestore rules before using collections in production. The provided rule assumes `shops/{shopId}.ownerId` contains the authenticated shop owner's Firebase UID; adjust it if production ownership is represented differently.
