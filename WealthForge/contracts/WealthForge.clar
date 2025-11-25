;; WealthForge - Progressive Asset Building Engine
;; A smart contract for systematic financial growth through forge-based accumulation

;; Constants
(define-constant forge-master tx-sender)
(define-constant err-master-only (err u100))
(define-constant err-forge-not-found (err u101))
(define-constant err-forge-exists (err u102))
(define-constant err-insufficient-assets (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-forge-inactive (err u105))
(define-constant err-unauthorized-call (err u106))

;; Data Variables
(define-data-var total-forges-created uint u0)
(define-data-var liquidation-charge uint u100) ;; 1% = 100 basis points

;; Data Maps
(define-map asset-forges
  { builder: principal }
  {
    forge-name: (string-ascii 50),
    objective-level: uint,
    asset-pool: uint,
    batch-size: uint,
    batch-frequency-blocks: uint, ;; blocks between scheduled batches
    last-batch-block: uint,
    forge-created-block: uint,
    forge-active: bool,
    auto-forge-enabled: bool
  }
)

(define-map builder-stats
  { builder: principal }
  { 
    total-forged: uint,
    total-liquidated: uint,
    bonus-tokens: uint
  }
)

(define-map forge-journal
  { builder: principal, journal-id: uint }
  {
    journal-amount: uint,
    block-number: uint,
    journal-type: (string-ascii 20) ;; "forge", "checkpoint", "bonus"
  }
)

(define-map builder-journal-count
  { builder: principal }
  { count: uint }
)

;; Read-only functions
(define-read-only (get-forge-info (builder principal))
  (map-get? asset-forges { builder: builder })
)

(define-read-only (get-builder-stats (builder principal))
  (default-to 
    { total-forged: u0, total-liquidated: u0, bonus-tokens: u0 }
    (map-get? builder-stats { builder: builder })
  )
)

(define-read-only (get-journal-entry (builder principal) (journal-id uint))
  (map-get? forge-journal { builder: builder, journal-id: journal-id })
)

(define-read-only (get-liquidation-charge)
  (var-get liquidation-charge)
)

(define-read-only (calculate-forge-progress (builder principal))
  (let (
    (forge (unwrap! (get-forge-info builder) (err err-forge-not-found)))
  )
    (ok {
      progress-level: (/ (* (get asset-pool forge) u10000) (get objective-level forge)),
      remaining-gap: (- (get objective-level forge) (get asset-pool forge))
    })
  )
)

(define-read-only (get-journal-count (builder principal))
  (default-to 
    { count: u0 }
    (map-get? builder-journal-count { builder: builder })
  )
)

(define-read-only (get-height)
  stacks-block-height
)

;; Public functions
(define-public (create-forge 
  (forge-name (string-ascii 50))
  (objective-level uint)
  (batch-size uint)
  (batch-frequency-blocks uint)
  (auto-forge-enabled bool)
)
  (let (
    (existing-forge (get-forge-info tx-sender))
    (creation-block stacks-block-height)
  )
    (asserts! (is-none existing-forge) err-forge-exists)
    (asserts! (> objective-level u0) err-invalid-amount)
    
    (map-set asset-forges
      { builder: tx-sender }
      {
        forge-name: forge-name,
        objective-level: objective-level,
        asset-pool: u0,
        batch-size: batch-size,
        batch-frequency-blocks: batch-frequency-blocks,
        last-batch-block: creation-block,
        forge-created-block: creation-block,
        forge-active: true,
        auto-forge-enabled: auto-forge-enabled
      }
    )
    
    (var-set total-forges-created (+ (var-get total-forges-created) u1))
    (ok true)
  )
)

(define-public (forge-batch (batch-amount uint))
  (let (
    (forge (unwrap! (get-forge-info tx-sender) err-forge-not-found))
    (stats (get-builder-stats tx-sender))
    (j-id (get count (get-journal-count tx-sender)))
    (current-block stacks-block-height)
  )
    (asserts! (> batch-amount u0) err-invalid-amount)
    (asserts! (get forge-active forge) err-forge-inactive)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? batch-amount tx-sender (as-contract tx-sender)))
    
    ;; Update forge assets
    (map-set asset-forges
      { builder: tx-sender }
      (merge forge {
        asset-pool: (+ (get asset-pool forge) batch-amount),
        last-batch-block: current-block
      })
    )
    
    ;; Update builder stats
    (map-set builder-stats
      { builder: tx-sender }
      (merge stats {
        total-forged: (+ (get total-forged stats) batch-amount)
      })
    )
    
    ;; Record journal entry
    (map-set forge-journal
      { builder: tx-sender, journal-id: j-id }
      {
        journal-amount: batch-amount,
        block-number: current-block,
        journal-type: "forge"
      }
    )
    
    ;; Increment journal counter
    (map-set builder-journal-count
      { builder: tx-sender }
      { count: (+ j-id u1) }
    )
    
    (ok true)
  )
)

(define-public (liquidate-assets (liquidation-amount uint))
  (let (
    (forge (unwrap! (get-forge-info tx-sender) err-forge-not-found))
    (stats (get-builder-stats tx-sender))
    (charge-amount (/ (* liquidation-amount (var-get liquidation-charge)) u10000))
    (net-liquidation (- liquidation-amount charge-amount))
  )
    (asserts! (> liquidation-amount u0) err-invalid-amount)
    (asserts! (>= (get asset-pool forge) liquidation-amount) err-insufficient-assets)
    
    ;; Transfer STX from contract to builder (minus charge)
    (try! (as-contract (stx-transfer? net-liquidation tx-sender tx-sender)))
    
    ;; Update forge assets
    (map-set asset-forges
      { builder: tx-sender }
      (merge forge {
        asset-pool: (- (get asset-pool forge) liquidation-amount)
      })
    )
    
    ;; Update builder stats
    (map-set builder-stats
      { builder: tx-sender }
      (merge stats {
        total-liquidated: (+ (get total-liquidated stats) liquidation-amount)
      })
    )
    
    (ok net-liquidation)
  )
)

(define-public (update-objective (new-objective uint))
  (let (
    (forge (unwrap! (get-forge-info tx-sender) err-forge-not-found))
  )
    (asserts! (> new-objective u0) err-invalid-amount)
    
    (map-set asset-forges
      { builder: tx-sender }
      (merge forge { objective-level: new-objective })
    )
    (ok true)
  )
)

(define-public (toggle-forge-status)
  (let (
    (forge (unwrap! (get-forge-info tx-sender) err-forge-not-found))
  )
    (map-set asset-forges
      { builder: tx-sender }
      (merge forge { forge-active: (not (get forge-active forge)) })
    )
    (ok (not (get forge-active forge)))
  )
)

(define-public (award-bonus (recipient principal) (bonus-amount uint))
  (let (
    (forge (unwrap! (get-forge-info recipient) err-forge-not-found))
    (stats (get-builder-stats recipient))
    (j-id (get count (get-journal-count recipient)))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender forge-master) err-master-only)
    (asserts! (> bonus-amount u0) err-invalid-amount)
    
    ;; Update forge assets
    (map-set asset-forges
      { builder: recipient }
      (merge forge {
        asset-pool: (+ (get asset-pool forge) bonus-amount)
      })
    )
    
    ;; Update builder stats with bonus tokens
    (map-set builder-stats
      { builder: recipient }
      (merge stats {
        bonus-tokens: (+ (get bonus-tokens stats) bonus-amount)
      })
    )
    
    ;; Record as bonus entry
    (map-set forge-journal
      { builder: recipient, journal-id: j-id }
      {
        journal-amount: bonus-amount,
        block-number: current-block,
        journal-type: "bonus"
      }
    )
    
    (map-set builder-journal-count
      { builder: recipient }
      { count: (+ j-id u1) }
    )
    
    (ok true)
  )
)

;; Admin functions
(define-public (modify-liquidation-charge (new-charge uint))
  (begin
    (asserts! (is-eq tx-sender forge-master) err-master-only)
    (asserts! (<= new-charge u1000) err-invalid-amount) ;; Max 10%
    (var-set liquidation-charge new-charge)
    (ok true)
  )
)