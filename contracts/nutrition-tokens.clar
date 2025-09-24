;; NutriFi Nutrition Tokens Contract
;; Token rewards system for healthy food purchases

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-TOKEN-OWNER (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-VENDOR-NOT-FOUND (err u104))
(define-constant ERR-VENDOR-ALREADY-REGISTERED (err u105))
(define-constant ERR-INVALID-PURCHASE (err u106))
(define-constant ERR-VENDOR-NOT-VERIFIED (err u107))
(define-constant ERR-INSUFFICIENT-VENDOR-BALANCE (err u108))

;; Token configuration
(define-constant TOKEN-NAME "NutriFi Token")
(define-constant TOKEN-SYMBOL "NUTRI")
(define-constant TOKEN-DECIMALS u6)
(define-constant MAX-SUPPLY u1000000000000) ;; 1 trillion tokens
(define-constant BASE-REWARD-RATE u100) ;; Base tokens per dollar spent

;; Data Variables
(define-data-var total-supply uint u0)
(define-data-var next-vendor-id uint u1)
(define-data-var total-purchases uint u0)
(define-data-var total-rewards-distributed uint u0)

;; Data Maps
(define-map token-balances principal uint)
(define-map vendor-registry uint {
  address: principal,
  name: (string-ascii 50),
  verified: bool,
  total-rewards-given: uint,
  reward-pool: uint
})
(define-map vendor-addresses principal uint)
(define-map purchase-history principal (list 100 {
  vendor-id: uint,
  amount: uint,
  category: uint,
  tokens-earned: uint,
  timestamp: uint
}))
(define-map user-statistics principal {
  total-purchases: uint,
  total-tokens-earned: uint,
  healthy-food-score: uint
})

;; Token Functions

;; Get token name
(define-read-only (get-name)
  (ok TOKEN-NAME)
)

;; Get token symbol
(define-read-only (get-symbol)
  (ok TOKEN-SYMBOL)
)

;; Get token decimals
(define-read-only (get-decimals)
  (ok TOKEN-DECIMALS)
)

;; Get balance
(define-read-only (get-balance (who principal))
  (ok (default-to u0 (map-get? token-balances who)))
)

;; Get total supply
(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

;; Transfer tokens
(define-public (transfer (amount uint) (from principal) (to principal))
  (begin
    (asserts! (or (is-eq from tx-sender) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-TOKEN-OWNER)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (let ((from-balance (default-to u0 (map-get? token-balances from))))
      (asserts! (>= from-balance amount) ERR-INSUFFICIENT-BALANCE)
      
      ;; Update balances
      (map-set token-balances from (- from-balance amount))
      (map-set token-balances to (+ (default-to u0 (map-get? token-balances to)) amount))
      
      (print { action: "transfer", from: from, to: to, amount: amount })
      (ok true)
    )
  )
)

;; Vendor Management

;; Register a new vendor
(define-public (register-vendor (name (string-ascii 50)))
  (let ((vendor-id (var-get next-vendor-id)))
    (asserts! (is-none (map-get? vendor-addresses tx-sender)) ERR-VENDOR-ALREADY-REGISTERED)
    
    ;; Create vendor record
    (map-set vendor-registry vendor-id {
      address: tx-sender,
      name: name,
      verified: false,
      total-rewards-given: u0,
      reward-pool: u0
    })
    
    ;; Map address to vendor ID
    (map-set vendor-addresses tx-sender vendor-id)
    
    ;; Increment next vendor ID
    (var-set next-vendor-id (+ vendor-id u1))
    
    (print { action: "vendor-registered", vendor-id: vendor-id, address: tx-sender, name: name })
    (ok vendor-id)
  )
)

;; Verify vendor (admin only)
(define-public (verify-vendor (vendor-id uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    
    (match (map-get? vendor-registry vendor-id)
      vendor-data
      (begin
        (map-set vendor-registry vendor-id (merge vendor-data { verified: true }))
        (print { action: "vendor-verified", vendor-id: vendor-id })
        (ok true)
      )
      ERR-VENDOR-NOT-FOUND
    )
  )
)

;; Add funds to vendor reward pool
(define-public (add-to-reward-pool (vendor-id uint) (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (match (map-get? vendor-registry vendor-id)
      vendor-data
      (begin
        (asserts! (is-eq (get address vendor-data) tx-sender) ERR-NOT-TOKEN-OWNER)
        
        ;; Transfer tokens from vendor to contract
        (let ((vendor-balance (default-to u0 (map-get? token-balances tx-sender))))
          (asserts! (>= vendor-balance amount) ERR-INSUFFICIENT-BALANCE)
          
          (map-set token-balances tx-sender (- vendor-balance amount))
          (map-set vendor-registry vendor-id 
            (merge vendor-data { reward-pool: (+ (get reward-pool vendor-data) amount) }))
          
          (print { action: "reward-pool-funded", vendor-id: vendor-id, amount: amount })
          (ok true)
        )
      )
      ERR-VENDOR-NOT-FOUND
    )
  )
)

;; Purchase and Reward System

;; Record purchase and mint reward tokens
(define-public (record-purchase (vendor-id uint) (purchase-amount uint) (food-category uint))
  (let (
    (vendor-data (unwrap! (map-get? vendor-registry vendor-id) ERR-VENDOR-NOT-FOUND))
    (reward-multiplier (calculate-reward-multiplier food-category))
    (tokens-to-mint (* (* purchase-amount BASE-REWARD-RATE) reward-multiplier))
    (current-history (default-to (list) (map-get? purchase-history tx-sender)))
    (current-stats (default-to { total-purchases: u0, total-tokens-earned: u0, healthy-food-score: u0 } 
                                (map-get? user-statistics tx-sender)))
  )
    (asserts! (get verified vendor-data) ERR-VENDOR-NOT-VERIFIED)
    (asserts! (> purchase-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (>= (get reward-pool vendor-data) tokens-to-mint) ERR-INSUFFICIENT-VENDOR-BALANCE)
    
    ;; Mint tokens to user
    (map-set token-balances tx-sender 
      (+ (default-to u0 (map-get? token-balances tx-sender)) tokens-to-mint))
    
    ;; Update total supply
    (var-set total-supply (+ (var-get total-supply) tokens-to-mint))
    
    ;; Update vendor reward pool and stats
    (map-set vendor-registry vendor-id
      (merge vendor-data {
        reward-pool: (- (get reward-pool vendor-data) tokens-to-mint),
        total-rewards-given: (+ (get total-rewards-given vendor-data) tokens-to-mint)
      }))
    
    ;; Update purchase history
    (let ((new-purchase {
      vendor-id: vendor-id,
      amount: purchase-amount,
      category: food-category,
      tokens-earned: tokens-to-mint,
      timestamp: stacks-block-height
    }))
      (map-set purchase-history tx-sender
        (unwrap-panic (as-max-len? (append current-history new-purchase) u100)))
    )
    
    ;; Update user statistics
    (map-set user-statistics tx-sender {
      total-purchases: (+ (get total-purchases current-stats) u1),
      total-tokens-earned: (+ (get total-tokens-earned current-stats) tokens-to-mint),
      healthy-food-score: (+ (get healthy-food-score current-stats) reward-multiplier)
    })
    
    ;; Update global statistics
    (var-set total-purchases (+ (var-get total-purchases) u1))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) tokens-to-mint))
    
    (print {
      action: "purchase-recorded",
      user: tx-sender,
      vendor-id: vendor-id,
      amount: purchase-amount,
      category: food-category,
      tokens-earned: tokens-to-mint
    })
    
    (ok tokens-to-mint)
  )
)

;; Calculate reward multiplier based on food category
(define-private (calculate-reward-multiplier (category uint))
  (if (is-eq category u1) u300  ;; Fruits & Vegetables - 3x multiplier
    (if (is-eq category u2) u200  ;; Whole Grains - 2x multiplier
      (if (is-eq category u3) u250  ;; Lean Proteins - 2.5x multiplier
        (if (is-eq category u4) u150  ;; Dairy & Alternatives - 1.5x multiplier
          (if (is-eq category u5) u200  ;; Nuts & Seeds - 2x multiplier
            u100  ;; Other/Default - 1x multiplier
          )
        )
      )
    )
  )
)

;; Read-only functions

;; Get vendor information
(define-read-only (get-vendor (vendor-id uint))
  (map-get? vendor-registry vendor-id)
)

;; Get vendor by address
(define-read-only (get-vendor-by-address (address principal))
  (match (map-get? vendor-addresses address)
    vendor-id (map-get? vendor-registry vendor-id)
    none
  )
)

;; Get purchase history
(define-read-only (get-purchase-history (user principal))
  (default-to (list) (map-get? purchase-history user))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (default-to { total-purchases: u0, total-tokens-earned: u0, healthy-food-score: u0 } 
              (map-get? user-statistics user))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-supply: (var-get total-supply),
    total-purchases: (var-get total-purchases),
    total-vendors: (- (var-get next-vendor-id) u1),
    total-rewards-distributed: (var-get total-rewards-distributed)
  }
)

