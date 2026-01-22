;; title: deadline-negotiator
;; version: 1.0.0
;; summary: Converts 'doc this by Friday' into open-ended philosophical questions
;; description: A smart contract that manages project deadlines, converts them into
;; philosophical frameworks, handles extension requests, and tracks negotiation history.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-state (err u104))
(define-constant err-unauthorized (err u105))

;; Deadline states
(define-constant state-active "active")
(define-constant state-converted "converted")
(define-constant state-extended "extended")
(define-constant state-completed "completed")
(define-constant state-expired "expired")

(define-constant max-extension-requests u5)
(define-constant default-extension-period u144) ;; ~1 day in blocks

;; Data Variables
(define-data-var deadline-counter uint u0)
(define-data-var total-conversions uint u0)
(define-data-var total-extensions uint u0)
(define-data-var total-negotiations uint u0)

;; Data Maps
(define-map deadlines
  { deadline-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    original-deadline: uint,
    current-deadline: uint,
    state: (string-ascii 20),
    created-at: uint,
    owner: principal,
    extension-count: uint,
    conversion-count: uint,
    is-active: bool
  }
)

(define-map philosophical-questions
  { deadline-id: uint, question-id: uint }
  {
    question: (string-ascii 500),
    created-at: uint,
    created-by: principal,
    depth-level: uint
  }
)

(define-map extension-requests
  { deadline-id: uint, request-id: uint }
  {
    requester: principal,
    requested-extension: uint,
    reason: (string-ascii 300),
    timestamp: uint,
    approved: bool,
    processed: bool
  }
)

(define-map negotiation-history
  { deadline-id: uint, negotiation-id: uint }
  {
    negotiator: principal,
    previous-state: (string-ascii 20),
    new-state: (string-ascii 20),
    timestamp: uint,
    notes: (string-ascii 300)
  }
)

(define-map user-deadline-stats
  { user: principal }
  {
    deadlines-created: uint,
    extensions-requested: uint,
    conversions-performed: uint,
    negotiations-initiated: uint
  }
)

;; Private Functions

(define-private (increment-deadline-counter)
  (let ((current (var-get deadline-counter)))
    (begin
      (var-set deadline-counter (+ current u1))
      current
    )
  )
)

(define-private (is-valid-state (state (string-ascii 20)))
  (or 
    (is-eq state state-active)
    (is-eq state state-converted)
    (is-eq state state-extended)
    (is-eq state state-completed)
    (is-eq state state-expired)
  )
)

(define-private (update-user-deadline-stats 
  (user principal) 
  (created-delta uint) 
  (extensions-delta uint) 
  (conversions-delta uint) 
  (negotiations-delta uint)
)
  (let (
    (current-stats (default-to 
      { deadlines-created: u0, extensions-requested: u0, conversions-performed: u0, negotiations-initiated: u0 }
      (map-get? user-deadline-stats { user: user })
    ))
  )
    (map-set user-deadline-stats
      { user: user }
      {
        deadlines-created: (+ (get deadlines-created current-stats) created-delta),
        extensions-requested: (+ (get extensions-requested current-stats) extensions-delta),
        conversions-performed: (+ (get conversions-performed current-stats) conversions-delta),
        negotiations-initiated: (+ (get negotiations-initiated current-stats) negotiations-delta)
      }
    )
  )
)

(define-private (record-negotiation 
  (deadline-id uint) 
  (negotiation-id uint) 
  (prev-state (string-ascii 20)) 
  (new-state (string-ascii 20)) 
  (notes (string-ascii 300))
)
  (begin
    (map-set negotiation-history
      { deadline-id: deadline-id, negotiation-id: negotiation-id }
      {
        negotiator: tx-sender,
        previous-state: prev-state,
        new-state: new-state,
        timestamp: stacks-block-height,
        notes: notes
      }
    )
    (var-set total-negotiations (+ (var-get total-negotiations) u1))
    true
  )
)

;; Public Functions

(define-public (create-deadline (title (string-ascii 100)) (deadline-block uint) (description (string-ascii 500)))
  (let (
    (deadline-id (increment-deadline-counter))
  )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> deadline-block stacks-block-height) err-invalid-input)
    
    (map-set deadlines
      { deadline-id: deadline-id }
      {
        title: title,
        description: description,
        original-deadline: deadline-block,
        current-deadline: deadline-block,
        state: state-active,
        created-at: stacks-block-height,
        owner: tx-sender,
        extension-count: u0,
        conversion-count: u0,
        is-active: true
      }
    )
    
    (update-user-deadline-stats tx-sender u1 u0 u0 u0)
    
    (ok deadline-id)
  )
)

(define-public (convert-to-philosophical-question (deadline-id uint) (question (string-ascii 500)) (depth uint))
  (let (
    (deadline (unwrap! (map-get? deadlines { deadline-id: deadline-id }) err-not-found))
    (conversion-id (get conversion-count deadline))
    (current-state (get state deadline))
  )
    (asserts! (is-eq tx-sender (get owner deadline)) err-owner-only)
    (asserts! (get is-active deadline) err-invalid-state)
    (asserts! (> (len question) u0) err-invalid-input)
    
    (map-set philosophical-questions
      { deadline-id: deadline-id, question-id: conversion-id }
      {
        question: question,
        created-at: stacks-block-height,
        created-by: tx-sender,
        depth-level: depth
      }
    )
    
    (map-set deadlines
      { deadline-id: deadline-id }
      (merge deadline {
        state: state-converted,
        conversion-count: (+ conversion-id u1)
      })
    )
    
    (record-negotiation deadline-id conversion-id current-state state-converted "Converted to philosophical question")
    (update-user-deadline-stats tx-sender u0 u0 u1 u0)
    (var-set total-conversions (+ (var-get total-conversions) u1))
    
    (ok conversion-id)
  )
)

(define-public (request-extension (deadline-id uint) (extension-blocks uint) (reason (string-ascii 300)))
  (let (
    (deadline (unwrap! (map-get? deadlines { deadline-id: deadline-id }) err-not-found))
    (request-id (get extension-count deadline))
  )
    (asserts! (get is-active deadline) err-invalid-state)
    (asserts! (< request-id max-extension-requests) err-invalid-input)
    (asserts! (> extension-blocks u0) err-invalid-input)
    
    (map-set extension-requests
      { deadline-id: deadline-id, request-id: request-id }
      {
        requester: tx-sender,
        requested-extension: extension-blocks,
        reason: reason,
        timestamp: stacks-block-height,
        approved: false,
        processed: false
      }
    )
    
    (map-set deadlines
      { deadline-id: deadline-id }
      (merge deadline {
        extension-count: (+ request-id u1)
      })
    )
    
    (update-user-deadline-stats tx-sender u0 u1 u0 u1)
    
    (ok request-id)
  )
)

(define-public (approve-extension (deadline-id uint) (request-id uint))
  (let (
    (deadline (unwrap! (map-get? deadlines { deadline-id: deadline-id }) err-not-found))
    (request (unwrap! (map-get? extension-requests { deadline-id: deadline-id, request-id: request-id }) err-not-found))
    (current-state (get state deadline))
  )
    (asserts! (is-eq tx-sender (get owner deadline)) err-owner-only)
    (asserts! (not (get processed request)) err-invalid-state)
    
    (let (
      (new-deadline (+ (get current-deadline deadline) (get requested-extension request)))
    )
      (map-set extension-requests
        { deadline-id: deadline-id, request-id: request-id }
        (merge request { approved: true, processed: true })
      )
      
      (map-set deadlines
        { deadline-id: deadline-id }
        (merge deadline {
          current-deadline: new-deadline,
          state: state-extended
        })
      )
      
      (record-negotiation deadline-id request-id current-state state-extended "Extension approved")
      (var-set total-extensions (+ (var-get total-extensions) u1))
      
      (ok new-deadline)
    )
  )
)

(define-public (complete-deadline (deadline-id uint))
  (let (
    (deadline (unwrap! (map-get? deadlines { deadline-id: deadline-id }) err-not-found))
    (current-state (get state deadline))
  )
    (asserts! (is-eq tx-sender (get owner deadline)) err-owner-only)
    (asserts! (get is-active deadline) err-invalid-state)
    
    (map-set deadlines
      { deadline-id: deadline-id }
      (merge deadline { state: state-completed, is-active: false })
    )
    
    (record-negotiation deadline-id u0 current-state state-completed "Deadline completed")
    
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-deadline (deadline-id uint))
  (ok (map-get? deadlines { deadline-id: deadline-id }))
)

(define-read-only (get-deadline-status (deadline-id uint))
  (let (
    (deadline (unwrap! (map-get? deadlines { deadline-id: deadline-id }) err-not-found))
  )
    (ok {
      state: (get state deadline),
      is-active: (get is-active deadline),
      current-deadline: (get current-deadline deadline),
      blocks-remaining: (if (> (get current-deadline deadline) stacks-block-height)
                          (- (get current-deadline deadline) stacks-block-height)
                          u0)
    })
  )
)

(define-read-only (get-philosophical-question (deadline-id uint) (question-id uint))
  (ok (map-get? philosophical-questions { deadline-id: deadline-id, question-id: question-id }))
)

(define-read-only (get-extension-request (deadline-id uint) (request-id uint))
  (ok (map-get? extension-requests { deadline-id: deadline-id, request-id: request-id }))
)

(define-read-only (get-negotiation-record (deadline-id uint) (negotiation-id uint))
  (ok (map-get? negotiation-history { deadline-id: deadline-id, negotiation-id: negotiation-id }))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-deadline-stats { user: user }))
)

(define-read-only (get-system-statistics)
  (ok {
    total-deadlines: (var-get deadline-counter),
    total-conversions: (var-get total-conversions),
    total-extensions: (var-get total-extensions),
    total-negotiations: (var-get total-negotiations)
  })
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

