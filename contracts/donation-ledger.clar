;; Church Transparency Ledger
;; A blockchain-based system for transparent tracking of church donations and expenditures

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-program-not-found (err u104))
(define-constant err-donation-not-found (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-paused (err u107))
(define-constant err-invalid-params (err u108))
(define-constant err-expenditure-not-found (err u109))

;; Data Variables
(define-data-var donation-counter uint u0)
(define-data-var program-counter uint u0)
(define-data-var expenditure-counter uint u0)
(define-data-var contract-paused bool false)
(define-data-var total-donations-received uint u0)
(define-data-var total-funds-allocated uint u0)
(define-data-var total-funds-spent uint u0)
(define-data-var unallocated-balance uint u0)

;; Data Maps

;; Administrator tracking
(define-map administrators principal bool)

;; Treasurer tracking for expenditure approval
(define-map treasurers principal bool)

;; Donation records
(define-map donations
  uint
  {
    donor: (optional principal),
    amount: uint,
    timestamp: uint,
    is-anonymous: bool,
    memo: (string-ascii 256)
  }
)

;; Program/Category tracking
(define-map programs
  uint
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    total-allocated: uint,
    total-spent: uint,
    current-balance: uint,
    created-at: uint,
    is-active: bool
  }
)

;; Program name to ID mapping
(define-map program-name-to-id (string-ascii 100) uint)

;; Fund allocations linking donations to programs
(define-map allocations
  { donation-id: uint, program-id: uint }
  {
    amount: uint,
    allocated-at: uint,
    allocated-by: principal
  }
)

;; Expenditure records
(define-map expenditures
  uint
  {
    program-id: uint,
    amount: uint,
    description: (string-ascii 500),
    recipient: (string-ascii 200),
    timestamp: uint,
    approved-by: principal,
    recorded-by: principal
  }
)

;; Allocation history by donation
(define-map donation-allocation-count uint uint)

;; Expenditure history by program
(define-map program-expenditure-count uint uint)

;; Initialize contract owner as first admin
(map-set administrators contract-owner true)
(map-set treasurers contract-owner true)

;; Read-only functions

(define-read-only (get-donation (donation-id uint))
  (map-get? donations donation-id)
)

(define-read-only (get-program (program-id uint))
  (map-get? programs program-id)
)

(define-read-only (get-program-by-name (program-name (string-ascii 100)))
  (match (map-get? program-name-to-id program-name)
    program-id (map-get? programs program-id)
    none
  )
)

(define-read-only (get-expenditure (expenditure-id uint))
  (map-get? expenditures expenditure-id)
)

(define-read-only (get-allocation (donation-id uint) (program-id uint))
  (map-get? allocations { donation-id: donation-id, program-id: program-id })
)

(define-read-only (is-administrator (account principal))
  (default-to false (map-get? administrators account))
)

(define-read-only (is-treasurer (account principal))
  (default-to false (map-get? treasurers account))
)

(define-read-only (get-contract-stats)
  {
    total-donations: (var-get total-donations-received),
    total-allocated: (var-get total-funds-allocated),
    total-spent: (var-get total-funds-spent),
    unallocated-balance: (var-get unallocated-balance),
    donation-count: (var-get donation-counter),
    program-count: (var-get program-counter),
    expenditure-count: (var-get expenditure-counter),
    is-paused: (var-get contract-paused)
  }
)

(define-read-only (get-program-balance (program-id uint))
  (match (map-get? programs program-id)
    program (ok (get current-balance program))
    err-program-not-found
  )
)

(define-read-only (get-donation-allocation-count (donation-id uint))
  (default-to u0 (map-get? donation-allocation-count donation-id))
)

(define-read-only (get-program-expenditure-count (program-id uint))
  (default-to u0 (map-get? program-expenditure-count program-id))
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; Private functions

(define-private (check-is-administrator)
  (ok (asserts! (is-administrator tx-sender) err-not-authorized))
)

(define-private (check-is-treasurer)
  (ok (asserts! (is-treasurer tx-sender) err-not-authorized))
)

(define-private (check-not-paused)
  (ok (asserts! (not (var-get contract-paused)) err-paused))
)

;; Public functions

;; Administrative functions

(define-public (add-administrator (new-admin principal))
  (begin
    (try! (check-is-administrator))
    (asserts! (not (is-administrator new-admin)) err-already-exists)
    (ok (map-set administrators new-admin true))
  )
)

(define-public (remove-administrator (admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (is-eq admin contract-owner)) err-not-authorized)
    (ok (map-delete administrators admin))
  )
)

(define-public (add-treasurer (new-treasurer principal))
  (begin
    (try! (check-is-administrator))
    (asserts! (not (is-treasurer new-treasurer)) err-already-exists)
    (ok (map-set treasurers new-treasurer true))
  )
)

(define-public (remove-treasurer (treasurer principal))
  (begin
    (try! (check-is-administrator))
    (asserts! (not (is-eq treasurer contract-owner)) err-not-authorized)
    (ok (map-delete treasurers treasurer))
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set contract-paused true))
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set contract-paused false))
  )
)

;; Donation recording

(define-public (record-donation (amount uint) (donor (optional principal)) (is-anonymous bool) (memo (string-ascii 256)))
  (let
    (
      (donation-id (+ (var-get donation-counter) u1))
      (current-time stacks-block-height)
    )
    (try! (check-not-paused))
    (try! (check-is-administrator))
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set donations donation-id {
      donor: donor,
      amount: amount,
      timestamp: current-time,
      is-anonymous: is-anonymous,
      memo: memo
    })
    
    (var-set donation-counter donation-id)
    (var-set total-donations-received (+ (var-get total-donations-received) amount))
    (var-set unallocated-balance (+ (var-get unallocated-balance) amount))
    (map-set donation-allocation-count donation-id u0)
    
    (ok donation-id)
  )
)

;; Program management

(define-public (create-program (name (string-ascii 100)) (description (string-ascii 500)))
  (let
    (
      (program-id (+ (var-get program-counter) u1))
      (current-time stacks-block-height)
    )
    (try! (check-not-paused))
    (try! (check-is-administrator))
    (asserts! (is-none (map-get? program-name-to-id name)) err-already-exists)
    
    (map-set programs program-id {
      name: name,
      description: description,
      total-allocated: u0,
      total-spent: u0,
      current-balance: u0,
      created-at: current-time,
      is-active: true
    })
    
    (map-set program-name-to-id name program-id)
    (var-set program-counter program-id)
    (map-set program-expenditure-count program-id u0)
    
    (ok program-id)
  )
)

(define-public (deactivate-program (program-id uint))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-program-not-found))
    )
    (try! (check-is-administrator))
    (asserts! (get is-active program) err-invalid-params)
    
    (ok (map-set programs program-id (merge program { is-active: false })))
  )
)

(define-public (reactivate-program (program-id uint))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-program-not-found))
    )
    (try! (check-is-administrator))
    (asserts! (not (get is-active program)) err-invalid-params)
    
    (ok (map-set programs program-id (merge program { is-active: true })))
  )
)

;; Fund allocation

(define-public (allocate-funds (donation-id uint) (program-id uint) (amount uint))
  (let
    (
      (donation (unwrap! (map-get? donations donation-id) err-donation-not-found))
      (program (unwrap! (map-get? programs program-id) err-program-not-found))
      (current-time stacks-block-height)
      (current-unallocated (var-get unallocated-balance))
    )
    (try! (check-not-paused))
    (try! (check-is-administrator))
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount current-unallocated) err-insufficient-funds)
    (asserts! (get is-active program) err-invalid-params)
    
    (map-set allocations
      { donation-id: donation-id, program-id: program-id }
      {
        amount: amount,
        allocated-at: current-time,
        allocated-by: tx-sender
      }
    )
    
    (map-set programs program-id (merge program {
      total-allocated: (+ (get total-allocated program) amount),
      current-balance: (+ (get current-balance program) amount)
    }))
    
    (var-set total-funds-allocated (+ (var-get total-funds-allocated) amount))
    (var-set unallocated-balance (- current-unallocated amount))
    (map-set donation-allocation-count donation-id (+ (get-donation-allocation-count donation-id) u1))
    
    (ok true)
  )
)

;; Expenditure recording

(define-public (record-expenditure (program-id uint) (amount uint) (description (string-ascii 500)) (recipient (string-ascii 200)))
  (let
    (
      (program (unwrap! (map-get? programs program-id) err-program-not-found))
      (expenditure-id (+ (var-get expenditure-counter) u1))
      (current-time stacks-block-height)
      (program-balance (get current-balance program))
    )
    (try! (check-not-paused))
    (try! (check-is-treasurer))
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount program-balance) err-insufficient-funds)
    (asserts! (get is-active program) err-invalid-params)
    
    (map-set expenditures expenditure-id {
      program-id: program-id,
      amount: amount,
      description: description,
      recipient: recipient,
      timestamp: current-time,
      approved-by: tx-sender,
      recorded-by: tx-sender
    })
    
    (map-set programs program-id (merge program {
      total-spent: (+ (get total-spent program) amount),
      current-balance: (- program-balance amount)
    }))
    
    (var-set expenditure-counter expenditure-id)
    (var-set total-funds-spent (+ (var-get total-funds-spent) amount))
    (map-set program-expenditure-count program-id (+ (get-program-expenditure-count program-id) u1))
    
    (ok expenditure-id)
  )
)

;; Batch operations for efficiency

(define-public (allocate-funds-evenly (donation-id uint) (program-ids (list 10 uint)))
  (let
    (
      (donation (unwrap! (map-get? donations donation-id) err-donation-not-found))
      (donation-amount (get amount donation))
      (program-count (len program-ids))
      (amount-per-program (/ donation-amount program-count))
    )
    (try! (check-not-paused))
    (try! (check-is-administrator))
    (asserts! (> program-count u0) err-invalid-params)
    (asserts! (> amount-per-program u0) err-invalid-amount)
    
    (ok (fold allocate-to-program-fold program-ids { donation-id: donation-id, amount: amount-per-program, success: true }))
  )
)

(define-private (allocate-to-program-fold (program-id uint) (state { donation-id: uint, amount: uint, success: bool }))
  (if (get success state)
    (match (allocate-funds (get donation-id state) program-id (get amount state))
      success-val state
      error-val (merge state { success: false })
    )
    state
  )
)

;; Query functions for transparency

(define-read-only (get-program-financial-summary (program-id uint))
  (match (map-get? programs program-id)
    program (ok {
      name: (get name program),
      total-allocated: (get total-allocated program),
      total-spent: (get total-spent program),
      current-balance: (get current-balance program),
      expenditure-count: (get-program-expenditure-count program-id),
      is-active: (get is-active program)
    })
    err-program-not-found
  )
)

(define-read-only (calculate-utilization-rate (program-id uint))
  (match (map-get? programs program-id)
    program
      (let
        (
          (allocated (get total-allocated program))
          (spent (get total-spent program))
        )
        (if (> allocated u0)
          (ok (/ (* spent u10000) allocated))  ;; Returns basis points (1/10000)
          (ok u0)
        )
      )
    err-program-not-found
  )
)

(define-read-only (get-overall-transparency-report)
  (let
    (
      (total-received (var-get total-donations-received))
      (total-allocated (var-get total-funds-allocated))
      (total-spent (var-get total-funds-spent))
      (unallocated (var-get unallocated-balance))
    )
    (ok {
      total-donations-received: total-received,
      total-funds-allocated: total-allocated,
      total-funds-spent: total-spent,
      unallocated-balance: unallocated,
      allocation-rate: (if (> total-received u0) (/ (* total-allocated u10000) total-received) u0),
      utilization-rate: (if (> total-allocated u0) (/ (* total-spent u10000) total-allocated) u0),
      donation-count: (var-get donation-counter),
      program-count: (var-get program-counter),
      expenditure-count: (var-get expenditure-counter)
    })
  )
)

;; title: donation-ledger
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

