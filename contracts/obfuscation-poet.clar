;; title: obfuscation-poet
;; version: 1.0.0
;; summary: Rewrites unclear documentation to be artfully incomprehensible
;; description: A smart contract that manages documentation entries with clarity levels,
;; tracks rewrite operations, and increases incomprehensibility over time.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-clarity (err u104))

(define-constant max-clarity u100)
(define-constant min-clarity u0)
(define-constant rewrite-penalty u15)

;; Data Variables
(define-data-var doc-counter uint u0)
(define-data-var total-rewrites uint u0)
(define-data-var total-docs uint u0)
(define-data-var system-incomprehensibility-score uint u0)

;; Data Maps
(define-map documentation-entries
  { doc-id: uint }
  {
    title: (string-ascii 100),
    content: (string-ascii 500),
    clarity-score: uint,
    rewrite-count: uint,
    created-at: uint,
    last-modified: uint,
    owner: principal,
    is-active: bool
  }
)

(define-map rewrite-history
  { doc-id: uint, rewrite-id: uint }
  {
    previous-clarity: uint,
    new-clarity: uint,
    timestamp: uint,
    rewriter: principal,
    incomprehensibility-delta: uint
  }
)

(define-map user-statistics
  { user: principal }
  {
    docs-created: uint,
    rewrites-performed: uint,
    total-incomprehensibility-contributed: uint
  }
)

;; Private Functions

(define-private (is-valid-clarity (score uint))
  (and (>= score min-clarity) (<= score max-clarity))
)

(define-private (calculate-incomprehensibility (clarity uint))
  (- max-clarity clarity)
)

(define-private (update-system-score (delta uint))
  (begin
    (var-set system-incomprehensibility-score 
      (+ (var-get system-incomprehensibility-score) delta))
    true
  )
)

(define-private (increment-doc-counter)
  (let ((current (var-get doc-counter)))
    (begin
      (var-set doc-counter (+ current u1))
      current
    )
  )
)

(define-private (update-user-stats (user principal) (docs-delta uint) (rewrites-delta uint) (incomp-delta uint))
  (let (
    (current-stats (default-to 
      { docs-created: u0, rewrites-performed: u0, total-incomprehensibility-contributed: u0 }
      (map-get? user-statistics { user: user })
    ))
  )
    (map-set user-statistics
      { user: user }
      {
        docs-created: (+ (get docs-created current-stats) docs-delta),
        rewrites-performed: (+ (get rewrites-performed current-stats) rewrites-delta),
        total-incomprehensibility-contributed: (+ (get total-incomprehensibility-contributed current-stats) incomp-delta)
      }
    )
  )
)

;; Public Functions

(define-public (create-documentation (title (string-ascii 100)) (content (string-ascii 500)) (initial-clarity uint))
  (let (
    (doc-id (increment-doc-counter))
    (incomp-score (calculate-incomprehensibility initial-clarity))
  )
    (asserts! (is-valid-clarity initial-clarity) err-invalid-clarity)
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len content) u0) err-invalid-input)
    
    (map-set documentation-entries
      { doc-id: doc-id }
      {
        title: title,
        content: content,
        clarity-score: initial-clarity,
        rewrite-count: u0,
        created-at: stacks-block-height,
        last-modified: stacks-block-height,
        owner: tx-sender,
        is-active: true
      }
    )
    
    (var-set total-docs (+ (var-get total-docs) u1))
    (update-user-stats tx-sender u1 u0 incomp-score)
    (update-system-score incomp-score)
    
    (ok doc-id)
  )
)

(define-public (rewrite-documentation (doc-id uint))
  (let (
    (doc (unwrap! (map-get? documentation-entries { doc-id: doc-id }) err-not-found))
    (current-clarity (get clarity-score doc))
    (new-clarity (if (>= current-clarity rewrite-penalty) 
                    (- current-clarity rewrite-penalty) 
                    min-clarity))
    (rewrite-id (get rewrite-count doc))
    (incomp-delta (- (calculate-incomprehensibility new-clarity) 
                    (calculate-incomprehensibility current-clarity)))
  )
    (asserts! (get is-active doc) err-invalid-input)
    (asserts! (is-eq tx-sender (get owner doc)) err-owner-only)
    
    (map-set documentation-entries
      { doc-id: doc-id }
      (merge doc {
        clarity-score: new-clarity,
        rewrite-count: (+ rewrite-id u1),
        last-modified: stacks-block-height
      })
    )
    
    (map-set rewrite-history
      { doc-id: doc-id, rewrite-id: rewrite-id }
      {
        previous-clarity: current-clarity,
        new-clarity: new-clarity,
        timestamp: stacks-block-height,
        rewriter: tx-sender,
        incomprehensibility-delta: incomp-delta
      }
    )
    
    (var-set total-rewrites (+ (var-get total-rewrites) u1))
    (update-user-stats tx-sender u0 u1 incomp-delta)
    (update-system-score incomp-delta)
    
    (ok new-clarity)
  )
)

(define-public (deactivate-documentation (doc-id uint))
  (let (
    (doc (unwrap! (map-get? documentation-entries { doc-id: doc-id }) err-not-found))
  )
    (asserts! (is-eq tx-sender (get owner doc)) err-owner-only)
    (asserts! (get is-active doc) err-invalid-input)
    
    (map-set documentation-entries
      { doc-id: doc-id }
      (merge doc { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-documentation (doc-id uint))
  (ok (map-get? documentation-entries { doc-id: doc-id }))
)

(define-read-only (get-clarity-score (doc-id uint))
  (let (
    (doc (unwrap! (map-get? documentation-entries { doc-id: doc-id }) err-not-found))
  )
    (ok (get clarity-score doc))
  )
)

(define-read-only (get-incomprehensibility-score (doc-id uint))
  (let (
    (doc (unwrap! (map-get? documentation-entries { doc-id: doc-id }) err-not-found))
  )
    (ok (calculate-incomprehensibility (get clarity-score doc)))
  )
)

(define-read-only (get-rewrite-history (doc-id uint) (rewrite-id uint))
  (ok (map-get? rewrite-history { doc-id: doc-id, rewrite-id: rewrite-id }))
)

(define-read-only (get-user-statistics (user principal))
  (ok (map-get? user-statistics { user: user }))
)

(define-read-only (get-system-statistics)
  (ok {
    total-docs: (var-get total-docs),
    total-rewrites: (var-get total-rewrites),
    system-incomprehensibility: (var-get system-incomprehensibility-score),
    doc-counter: (var-get doc-counter)
  })
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

