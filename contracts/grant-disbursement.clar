;; NGO Grant Disbursement Ledger Contract
;; Manages milestone-based grant disbursement for NGO projects

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-milestone-not-ready (err u106))
(define-constant err-already-completed (err u107))
(define-constant err-invalid-milestone (err u108))
(define-constant err-not-validator (err u109))
(define-constant err-already-validated (err u110))
(define-constant err-invalid-params (err u111))
(define-constant err-project-inactive (err u112))

;; Data Variables
(define-data-var grant-nonce uint u0)
(define-data-var project-nonce uint u0)
(define-data-var milestone-nonce uint u0)
(define-data-var disbursement-nonce uint u0)

;; Data Maps
(define-map grants
  { grant-id: uint }
  {
    funder: principal,
    total-amount: uint,
    disbursed-amount: uint,
    milestone-count: uint,
    validator: principal,
    active: bool,
    created-at: uint
  }
)

(define-map projects
  { project-id: uint }
  {
    grant-id: uint,
    ngo: principal,
    total-allocated: uint,
    total-disbursed: uint,
    milestone-count: uint,
    completed-milestones: uint,
    active: bool,
    created-at: uint
  }
)

(define-map milestones
  { milestone-id: uint }
  {
    project-id: uint,
    sequence-number: uint,
    amount: uint,
    completed: bool,
    validated: bool,
    validator: principal,
    completed-at: uint,
    validated-at: uint
  }
)

(define-map disbursements
  { disbursement-id: uint }
  {
    milestone-id: uint,
    project-id: uint,
    grant-id: uint,
    recipient: principal,
    amount: uint,
    timestamp: uint
  }
)

(define-map grant-balances
  { grant-id: uint }
  { balance: uint }
)

;; Read-only functions
(define-read-only (get-grant (grant-id uint))
  (map-get? grants { grant-id: grant-id })
)

(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-disbursement (disbursement-id uint))
  (map-get? disbursements { disbursement-id: disbursement-id })
)

(define-read-only (get-grant-balance (grant-id uint))
  (default-to { balance: u0 } (map-get? grant-balances { grant-id: grant-id }))
)

(define-read-only (get-grant-nonce)
  (var-get grant-nonce)
)

(define-read-only (get-project-nonce)
  (var-get project-nonce)
)

(define-read-only (get-milestone-nonce)
  (var-get milestone-nonce)
)

(define-read-only (get-disbursement-nonce)
  (var-get disbursement-nonce)
)

;; Public functions
(define-public (create-grant (total-amount uint) (milestone-count uint) (validator principal))
  (let
    (
      (grant-id (+ (var-get grant-nonce) u1))
    )
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (> milestone-count u0) err-invalid-params)
    (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))
    (map-set grants
      { grant-id: grant-id }
      {
        funder: tx-sender,
        total-amount: total-amount,
        disbursed-amount: u0,
        milestone-count: milestone-count,
        validator: validator,
        active: true,
        created-at: burn-block-height
      }
    )
    (map-set grant-balances
      { grant-id: grant-id }
      { balance: total-amount }
    )
    (var-set grant-nonce grant-id)
    (ok grant-id)
  )
)

(define-public (create-project (grant-id uint) (total-allocated uint) (milestone-count uint))
  (let
    (
      (project-id (+ (var-get project-nonce) u1))
      (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
      (grant-balance (get balance (get-grant-balance grant-id)))
    )
    (asserts! (get active grant) err-project-inactive)
    (asserts! (> total-allocated u0) err-invalid-amount)
    (asserts! (> milestone-count u0) err-invalid-params)
    (asserts! (<= milestone-count (get milestone-count grant)) err-invalid-params)
    (asserts! (<= total-allocated grant-balance) err-insufficient-funds)
    (map-set projects
      { project-id: project-id }
      {
        grant-id: grant-id,
        ngo: tx-sender,
        total-allocated: total-allocated,
        total-disbursed: u0,
        milestone-count: milestone-count,
        completed-milestones: u0,
        active: true,
        created-at: burn-block-height
      }
    )
    (var-set project-nonce project-id)
    (ok project-id)
  )
)

(define-public (create-milestone (project-id uint) (sequence-number uint) (amount uint))
  (let
    (
      (milestone-id (+ (var-get milestone-nonce) u1))
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get ngo project)) err-unauthorized)
    (asserts! (get active project) err-project-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= sequence-number (get milestone-count project)) err-invalid-milestone)
    (map-set milestones
      { milestone-id: milestone-id }
      {
        project-id: project-id,
        sequence-number: sequence-number,
        amount: amount,
        completed: false,
        validated: false,
        validator: (get validator (unwrap! (get-grant (get grant-id project)) err-not-found)),
        completed-at: u0,
        validated-at: u0
      }
    )
    (var-set milestone-nonce milestone-id)
    (ok milestone-id)
  )
)

(define-public (complete-milestone (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
      (project (unwrap! (map-get? projects { project-id: (get project-id milestone) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get ngo project)) err-unauthorized)
    (asserts! (not (get completed milestone)) err-already-completed)
    (asserts! (get active project) err-project-inactive)
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone { completed: true, completed-at: burn-block-height })
    )
    (ok true)
  )
)

(define-public (validate-milestone (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
      (project (unwrap! (map-get? projects { project-id: (get project-id milestone) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get validator milestone)) err-not-validator)
    (asserts! (get completed milestone) err-milestone-not-ready)
    (asserts! (not (get validated milestone)) err-already-validated)
    (asserts! (get active project) err-project-inactive)
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone { validated: true, validated-at: burn-block-height })
    )
    (ok true)
  )
)

(define-public (disburse-funds (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
      (project (unwrap! (map-get? projects { project-id: (get project-id milestone) }) err-not-found))
      (grant (unwrap! (map-get? grants { grant-id: (get grant-id project) }) err-not-found))
      (grant-balance (get balance (get-grant-balance (get grant-id project))))
      (disbursement-id (+ (var-get disbursement-nonce) u1))
      (amount (get amount milestone))
    )
    (asserts! (get validated milestone) err-milestone-not-ready)
    (asserts! (get active project) err-project-inactive)
    (asserts! (get active grant) err-project-inactive)
    (asserts! (<= amount grant-balance) err-insufficient-funds)
    (try! (as-contract (stx-transfer? amount tx-sender (get ngo project))))
    (map-set grant-balances
      { grant-id: (get grant-id project) }
      { balance: (- grant-balance amount) }
    )
    (map-set grants
      { grant-id: (get grant-id project) }
      (merge grant { disbursed-amount: (+ (get disbursed-amount grant) amount) })
    )
    (map-set projects
      { project-id: (get project-id milestone) }
      (merge project 
        { 
          total-disbursed: (+ (get total-disbursed project) amount),
          completed-milestones: (+ (get completed-milestones project) u1)
        }
      )
    )
    (map-set disbursements
      { disbursement-id: disbursement-id }
      {
        milestone-id: milestone-id,
        project-id: (get project-id milestone),
        grant-id: (get grant-id project),
        recipient: (get ngo project),
        amount: amount,
        timestamp: burn-block-height
      }
    )
    (var-set disbursement-nonce disbursement-id)
    (ok disbursement-id)
  )
)

(define-public (deactivate-grant (grant-id uint))
  (let
    (
      (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get funder grant)) err-unauthorized)
    (map-set grants
      { grant-id: grant-id }
      (merge grant { active: false })
    )
    (ok true)
  )
)

(define-public (deactivate-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (grant (unwrap! (map-get? grants { grant-id: (get grant-id project) }) err-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender (get ngo project))
      (is-eq tx-sender (get funder grant))
    ) err-unauthorized)
    (map-set projects
      { project-id: project-id }
      (merge project { active: false })
    )
    (ok true)
  )
)

(define-public (update-validator (grant-id uint) (new-validator principal))
  (let
    (
      (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get funder grant)) err-unauthorized)
    (map-set grants
      { grant-id: grant-id }
      (merge grant { validator: new-validator })
    )
    (ok true)
  )
)

(define-public (withdraw-remaining-funds (grant-id uint))
  (let
    (
      (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
      (grant-balance (get balance (get-grant-balance grant-id)))
    )
    (asserts! (is-eq tx-sender (get funder grant)) err-unauthorized)
    (asserts! (not (get active grant)) err-project-inactive)
    (asserts! (> grant-balance u0) err-insufficient-funds)
    (try! (as-contract (stx-transfer? grant-balance tx-sender (get funder grant))))
    (map-set grant-balances
      { grant-id: grant-id }
      { balance: u0 }
    )
    (ok grant-balance)
  )
)

;; title: grant-disbursement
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

