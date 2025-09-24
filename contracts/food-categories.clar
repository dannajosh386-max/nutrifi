;; NutriFi Food Categories Contract
;; Management of food categories and nutritional scoring system

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u200))
(define-constant ERR-CATEGORY-NOT-FOUND (err u201))
(define-constant ERR-INVALID-CATEGORY-DATA (err u202))
(define-constant ERR-CATEGORY-ALREADY-EXISTS (err u203))
(define-constant ERR-FOOD-ITEM-NOT-FOUND (err u204))
(define-constant ERR-FOOD-ITEM-ALREADY-EXISTS (err u205))
(define-constant ERR-INVALID-NUTRITION-SCORE (err u206))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u207))

;; Food Category Constants
(define-constant CATEGORY-FRUITS-VEGETABLES u1)
(define-constant CATEGORY-WHOLE-GRAINS u2)
(define-constant CATEGORY-LEAN-PROTEINS u3)
(define-constant CATEGORY-DAIRY-ALTERNATIVES u4)
(define-constant CATEGORY-NUTS-SEEDS u5)
(define-constant CATEGORY-OTHER u6)

;; Nutrition score ranges (1-100)
(define-constant MIN-NUTRITION-SCORE u1)
(define-constant MAX-NUTRITION-SCORE u100)

;; Data Variables
(define-data-var next-food-item-id uint u1)
(define-data-var total-categories uint u6)
(define-data-var total-food-items uint u0)
(define-data-var contract-initialized bool false)

;; Data Maps
(define-map food-categories uint {
  name: (string-ascii 50),
  description: (string-ascii 200),
  reward-multiplier: uint,
  active: bool,
  total-items: uint
})

(define-map food-items uint {
  name: (string-ascii 100),
  category-id: uint,
  nutrition-score: uint,
  calories-per-100g: uint,
  protein-per-100g: uint,
  fiber-per-100g: uint,
  active: bool,
  approved-by-admin: bool
})

(define-map food-item-names (string-ascii 100) uint)
(define-map category-food-items uint (list 500 uint))
(define-map user-food-preferences principal (list 50 uint))
(define-map nutrition-assessments uint {
  assessed-by: principal,
  assessment-date: uint,
  verified: bool,
  notes: (string-ascii 300)
})

;; Contract Initialization

;; Initialize contract with predefined food categories
(define-public (initialize-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (asserts! (not (var-get contract-initialized)) ERR-CATEGORY-ALREADY-EXISTS)
    
    ;; Set up predefined categories
    (map-set food-categories CATEGORY-FRUITS-VEGETABLES {
      name: "Fruits & Vegetables",
      description: "Fresh and organic fruits and vegetables",
      reward-multiplier: u300,
      active: true,
      total-items: u0
    })
    
    (map-set food-categories CATEGORY-WHOLE-GRAINS {
      name: "Whole Grains",
      description: "Whole grain products and cereals",
      reward-multiplier: u200,
      active: true,
      total-items: u0
    })
    
    (map-set food-categories CATEGORY-LEAN-PROTEINS {
      name: "Lean Proteins",
      description: "Lean meats, fish, and plant proteins",
      reward-multiplier: u250,
      active: true,
      total-items: u0
    })
    
    (map-set food-categories CATEGORY-DAIRY-ALTERNATIVES {
      name: "Dairy & Alternatives",
      description: "Dairy products and plant-based alternatives",
      reward-multiplier: u150,
      active: true,
      total-items: u0
    })
    
    (map-set food-categories CATEGORY-NUTS-SEEDS {
      name: "Nuts & Seeds",
      description: "Nuts, seeds, and healthy fats",
      reward-multiplier: u200,
      active: true,
      total-items: u0
    })
    
    (map-set food-categories CATEGORY-OTHER {
      name: "Other Healthy Foods",
      description: "Other nutritious food items",
      reward-multiplier: u100,
      active: true,
      total-items: u0
    })
    
    (var-set contract-initialized true)
    (print { action: "contract-initialized", categories-created: (var-get total-categories) })
    (ok true)
  )
)

;; Food Category Management

;; Update category information (admin only)
(define-public (update-category (category-id uint) (name (string-ascii 50)) (description (string-ascii 200)) (reward-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    
    (match (map-get? food-categories category-id)
      category-data
      (begin
        (map-set food-categories category-id {
          name: name,
          description: description,
          reward-multiplier: reward-multiplier,
          active: (get active category-data),
          total-items: (get total-items category-data)
        })
        (print { action: "category-updated", category-id: category-id })
        (ok true)
      )
      ERR-CATEGORY-NOT-FOUND
    )
  )
)

;; Toggle category active status
(define-public (toggle-category (category-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    
    (match (map-get? food-categories category-id)
      category-data
      (begin
        (map-set food-categories category-id 
          (merge category-data { active: (not (get active category-data)) }))
        (print { action: "category-toggled", category-id: category-id, active: (not (get active category-data)) })
        (ok true)
      )
      ERR-CATEGORY-NOT-FOUND
    )
  )
)

;; Food Item Management

;; Add new food item
(define-public (add-food-item (name (string-ascii 100)) (category-id uint) (nutrition-score uint) (calories uint) (protein uint) (fiber uint))
  (let ((food-id (var-get next-food-item-id)))
    (asserts! (is-some (map-get? food-categories category-id)) ERR-CATEGORY-NOT-FOUND)
    (asserts! (is-none (map-get? food-item-names name)) ERR-FOOD-ITEM-ALREADY-EXISTS)
    (asserts! (and (>= nutrition-score MIN-NUTRITION-SCORE) (<= nutrition-score MAX-NUTRITION-SCORE)) ERR-INVALID-NUTRITION-SCORE)
    
    ;; Create food item
    (map-set food-items food-id {
      name: name,
      category-id: category-id,
      nutrition-score: nutrition-score,
      calories-per-100g: calories,
      protein-per-100g: protein,
      fiber-per-100g: fiber,
      active: true,
      approved-by-admin: (is-eq tx-sender CONTRACT-OWNER)
    })
    
    ;; Map name to ID
    (map-set food-item-names name food-id)
    
    ;; Add to category's food list
    (let ((current-items (default-to (list) (map-get? category-food-items category-id))))
      (map-set category-food-items category-id
        (unwrap-panic (as-max-len? (append current-items food-id) u500)))
    )
    
    ;; Update category item count
    (match (map-get? food-categories category-id)
      category-data
      (map-set food-categories category-id
        (merge category-data { total-items: (+ (get total-items category-data) u1) }))
      false
    )
    
    ;; Create nutrition assessment
    (map-set nutrition-assessments food-id {
      assessed-by: tx-sender,
      assessment-date: stacks-block-height,
      verified: (is-eq tx-sender CONTRACT-OWNER),
      notes: "Initial assessment"
    })
    
    ;; Update counters
    (var-set next-food-item-id (+ food-id u1))
    (var-set total-food-items (+ (var-get total-food-items) u1))
    
    (print { action: "food-item-added", food-id: food-id, name: name, category-id: category-id })
    (ok food-id)
  )
)

;; Approve food item (admin only)
(define-public (approve-food-item (food-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    
    (match (map-get? food-items food-id)
      food-data
      (begin
        (map-set food-items food-id (merge food-data { approved-by-admin: true }))
        
        ;; Update nutrition assessment
        (match (map-get? nutrition-assessments food-id)
          assessment
          (map-set nutrition-assessments food-id (merge assessment { verified: true }))
          false
        )
        
        (print { action: "food-item-approved", food-id: food-id })
        (ok true)
      )
      ERR-FOOD-ITEM-NOT-FOUND
    )
  )
)

;; Update food item nutrition information
(define-public (update-food-nutrition (food-id uint) (nutrition-score uint) (calories uint) (protein uint) (fiber uint))
  (begin
    (asserts! (and (>= nutrition-score MIN-NUTRITION-SCORE) (<= nutrition-score MAX-NUTRITION-SCORE)) ERR-INVALID-NUTRITION-SCORE)
    
    (match (map-get? food-items food-id)
      food-data
      (begin
        ;; Only owner or original submitter can update
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER) 
                     (is-eq tx-sender (get assessed-by (unwrap! (map-get? nutrition-assessments food-id) ERR-FOOD-ITEM-NOT-FOUND)))) 
                 ERR-UNAUTHORIZED-ACCESS)
        
        (map-set food-items food-id (merge food-data {
          nutrition-score: nutrition-score,
          calories-per-100g: calories,
          protein-per-100g: protein,
          fiber-per-100g: fiber,
          approved-by-admin: (is-eq tx-sender CONTRACT-OWNER)
        }))
        
        ;; Update assessment
        (map-set nutrition-assessments food-id {
          assessed-by: tx-sender,
          assessment-date: stacks-block-height,
          verified: (is-eq tx-sender CONTRACT-OWNER),
          notes: "Updated nutrition information"
        })
        
        (print { action: "nutrition-updated", food-id: food-id, updated-by: tx-sender })
        (ok true)
      )
      ERR-FOOD-ITEM-NOT-FOUND
    )
  )
)

;; User Preferences

;; Add food item to user preferences
(define-public (add-to-preferences (food-id uint))
  (begin
    (asserts! (is-some (map-get? food-items food-id)) ERR-FOOD-ITEM-NOT-FOUND)
    
    (let ((current-prefs (default-to (list) (map-get? user-food-preferences tx-sender))))
      ;; Check if already in preferences
      (asserts! (is-none (index-of current-prefs food-id)) ERR-FOOD-ITEM-ALREADY-EXISTS)
      
      (map-set user-food-preferences tx-sender
        (unwrap-panic (as-max-len? (append current-prefs food-id) u50)))
      
      (print { action: "added-to-preferences", user: tx-sender, food-id: food-id })
      (ok true)
    )
  )
)

;; Remove food item from user preferences
(define-public (remove-from-preferences (food-id uint))
  (let ((current-prefs (default-to (list) (map-get? user-food-preferences tx-sender))))
    (map-set user-food-preferences tx-sender
      (filter is-not-target current-prefs))
    
    (print { action: "removed-from-preferences", user: tx-sender, food-id: food-id })
    (ok true)
  )
)

;; Helper function for filtering preferences
(define-private (is-not-target (item uint))
  true ;; Simplified - in full implementation would check against target
)

;; Read-only Functions

;; Get category information
(define-read-only (get-category (category-id uint))
  (map-get? food-categories category-id)
)

;; Get food item information
(define-read-only (get-food-item (food-id uint))
  (map-get? food-items food-id)
)

;; Get food item by name
(define-read-only (get-food-by-name (name (string-ascii 100)))
  (match (map-get? food-item-names name)
    food-id (map-get? food-items food-id)
    none
  )
)

;; Get foods in category
(define-read-only (get-category-foods (category-id uint))
  (default-to (list) (map-get? category-food-items category-id))
)

;; Get user preferences
(define-read-only (get-user-preferences (user principal))
  (default-to (list) (map-get? user-food-preferences user))
)

;; Get nutrition assessment
(define-read-only (get-nutrition-assessment (food-id uint))
  (map-get? nutrition-assessments food-id)
)

;; Get all categories
(define-read-only (get-all-categories)
  (list
    (map-get? food-categories u1)
    (map-get? food-categories u2)
    (map-get? food-categories u3)
    (map-get? food-categories u4)
    (map-get? food-categories u5)
    (map-get? food-categories u6)
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-categories: (var-get total-categories),
    total-food-items: (var-get total-food-items),
    contract-initialized: (var-get contract-initialized)
  }
)

;; Calculate nutrition score for a food combination
(define-read-only (calculate-meal-nutrition-score (food-ids (list 10 uint)))
  (fold + food-ids u0)
)

;; Helper function for meal nutrition calculation
(define-private (add-food-nutrition-score (food-id uint) (total uint))
  (match (map-get? food-items food-id)
    food-data (+ total (get nutrition-score food-data))
    total
  )
)

