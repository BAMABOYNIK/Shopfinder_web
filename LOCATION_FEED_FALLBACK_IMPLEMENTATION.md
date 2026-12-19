# Customer feed fallback implementation

Customer-facing location feeds now prefer local inventory but avoid sparse 2–3 item sections while broader eligible inventory exists.

- Shop dashboard: shops inside the selected radius are first; nearest category-eligible shops outside the radius fill up to 8 total cards. No duplicates.
- Product discovery: Nearby, Offers Near You, Recently Added Near You, City, State, and National sections include the broader eligible cached catalog, displayed through the existing 20-item pagination and Load More controls. Nearby/local matches stay first and product constraints remain strict.
- Category full page: products passed from the previous screen stay first, then the full catalog is merged for the same category only, without duplicates.
- Search/category/product-type constraints are not relaxed; only geographic scarcity is relaxed.
- The fallback naturally disappears as more local shops/products are added because local matches always occupy the feed first.
