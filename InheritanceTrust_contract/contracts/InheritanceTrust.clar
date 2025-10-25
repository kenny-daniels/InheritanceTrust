;; title: InheritanceTrust
;; version: 1.0.0
;; summary: A smart contract for managing estate funds with multi-party approval
;; description: This contract allows estate owners to deposit funds that require
;; approval from multiple beneficiaries or executors before distribution.

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ESTATE-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-APPROVED (err u102))
(define-constant ERR-NOT-EXECUTOR (err u103))
(define-constant ERR-NOT-BENEFICIARY (err u104))
(define-constant ERR-INSUFFICIENT-APPROVALS (err u105))
(define-constant ERR-ALREADY-EXECUTED (err u106))
(define-constant ERR-ESTATE-EXISTS (err u107))
(define-constant ERR-INVALID-THRESHOLD (err u108))
(define-constant ERR-INSUFFICIENT-FUNDS (err u109))
(define-constant ERR-WITHDRAWAL-NOT-FOUND (err u110))

;; data vars
(define-data-var estate-nonce uint u0)
(define-data-var withdrawal-nonce uint u0)

;; data maps
;; Estate structure: stores estate details
(define-map estates
    { estate-id: uint }
    {
        owner: principal,
        balance: uint,
        required-approvals: uint,
        active: bool
    }
)

;; Executors: principals who can approve withdrawals
(define-map executors
    { estate-id: uint, executor: principal }
    { authorized: bool }
)

;; Beneficiaries: principals who can receive funds
(define-map beneficiaries
    { estate-id: uint, beneficiary: principal }
    { authorized: bool }
)

;; Withdrawal requests
(define-map withdrawal-requests
    { withdrawal-id: uint }
    {
        estate-id: uint,
        beneficiary: principal,
        amount: uint,
        approvals: uint,
        executed: bool
    }
)

;; Track approvals for each withdrawal
(define-map withdrawal-approvals
    { withdrawal-id: uint, executor: principal }
    { approved: bool }
)

;; public functions

;; Create a new estate with executors and beneficiaries
(define-public (create-estate (executors-list (list 10 principal))
                             (beneficiaries-list (list 10 principal))
                             (required-approvals uint))
    (let
        (
            (estate-id (var-get estate-nonce))
            (executor-count (len executors-list))
        )
        ;; Validate required approvals doesn't exceed executor count
        (asserts! (<= required-approvals executor-count) ERR-INVALID-THRESHOLD)
        (asserts! (> required-approvals u0) ERR-INVALID-THRESHOLD)

        ;; Create estate
        (map-set estates
            { estate-id: estate-id }
            {
                owner: tx-sender,
                balance: u0,
                required-approvals: required-approvals,
                active: true
            }
        )

        ;; Add executors
        (map add-executor-helper executors-list (list estate-id estate-id estate-id estate-id estate-id estate-id estate-id estate-id estate-id estate-id))

        ;; Add beneficiaries
        (map add-beneficiary-helper beneficiaries-list (list estate-id estate-id estate-id estate-id estate-id estate-id estate-id estate-id estate-id estate-id))

        ;; Increment nonce
        (var-set estate-nonce (+ estate-id u1))

        (ok estate-id)
    )
)

;; Deposit funds into an estate
(define-public (deposit-funds (estate-id uint) (amount uint))
    (let
        (
            (estate (unwrap! (map-get? estates { estate-id: estate-id }) ERR-ESTATE-NOT-FOUND))
        )
        ;; Verify estate is active
        (asserts! (get active estate) ERR-NOT-AUTHORIZED)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update estate balance
        (map-set estates
            { estate-id: estate-id }
            (merge estate { balance: (+ (get balance estate) amount) })
        )

        (ok true)
    )
)

;; Request a withdrawal (must be a beneficiary)
(define-public (request-withdrawal (estate-id uint) (amount uint))
    (let
        (
            (estate (unwrap! (map-get? estates { estate-id: estate-id }) ERR-ESTATE-NOT-FOUND))
            (beneficiary-status (unwrap! (map-get? beneficiaries { estate-id: estate-id, beneficiary: tx-sender }) ERR-NOT-BENEFICIARY))
            (withdrawal-id (var-get withdrawal-nonce))
        )
        ;; Verify caller is authorized beneficiary
        (asserts! (get authorized beneficiary-status) ERR-NOT-BENEFICIARY)

        ;; Verify estate is active
        (asserts! (get active estate) ERR-NOT-AUTHORIZED)

        ;; Verify sufficient funds
        (asserts! (<= amount (get balance estate)) ERR-INSUFFICIENT-FUNDS)

        ;; Create withdrawal request
        (map-set withdrawal-requests
            { withdrawal-id: withdrawal-id }
            {
                estate-id: estate-id,
                beneficiary: tx-sender,
                amount: amount,
                approvals: u0,
                executed: false
            }
        )

        ;; Increment withdrawal nonce
        (var-set withdrawal-nonce (+ withdrawal-id u1))

        (ok withdrawal-id)
    )
)

;; Approve a withdrawal request (must be an executor)
(define-public (approve-withdrawal (withdrawal-id uint))
    (let
        (
            (withdrawal (unwrap! (map-get? withdrawal-requests { withdrawal-id: withdrawal-id }) ERR-WITHDRAWAL-NOT-FOUND))
            (estate-id (get estate-id withdrawal))
            (executor-status (unwrap! (map-get? executors { estate-id: estate-id, executor: tx-sender }) ERR-NOT-EXECUTOR))
            (already-approved (default-to { approved: false } (map-get? withdrawal-approvals { withdrawal-id: withdrawal-id, executor: tx-sender })))
        )
        ;; Verify caller is authorized executor
        (asserts! (get authorized executor-status) ERR-NOT-EXECUTOR)

        ;; Verify not already approved by this executor
        (asserts! (not (get approved already-approved)) ERR-ALREADY-APPROVED)

        ;; Verify not already executed
        (asserts! (not (get executed withdrawal)) ERR-ALREADY-EXECUTED)

        ;; Record approval
        (map-set withdrawal-approvals
            { withdrawal-id: withdrawal-id, executor: tx-sender }
            { approved: true }
        )

        ;; Update approval count
        (map-set withdrawal-requests
            { withdrawal-id: withdrawal-id }
            (merge withdrawal { approvals: (+ (get approvals withdrawal) u1) })
        )

        (ok true)
    )
)

;; Execute a withdrawal once sufficient approvals are obtained
(define-public (execute-withdrawal (withdrawal-id uint))
    (let
        (
            (withdrawal (unwrap! (map-get? withdrawal-requests { withdrawal-id: withdrawal-id }) ERR-WITHDRAWAL-NOT-FOUND))
            (estate-id (get estate-id withdrawal))
            (estate (unwrap! (map-get? estates { estate-id: estate-id }) ERR-ESTATE-NOT-FOUND))
            (amount (get amount withdrawal))
            (beneficiary (get beneficiary withdrawal))
        )
        ;; Verify not already executed
        (asserts! (not (get executed withdrawal)) ERR-ALREADY-EXECUTED)

        ;; Verify sufficient approvals
        (asserts! (>= (get approvals withdrawal) (get required-approvals estate)) ERR-INSUFFICIENT-APPROVALS)

        ;; Verify sufficient funds
        (asserts! (<= amount (get balance estate)) ERR-INSUFFICIENT-FUNDS)

        ;; Mark as executed
        (map-set withdrawal-requests
            { withdrawal-id: withdrawal-id }
            (merge withdrawal { executed: true })
        )

        ;; Update estate balance
        (map-set estates
            { estate-id: estate-id }
            (merge estate { balance: (- (get balance estate) amount) })
        )

        ;; Transfer funds to beneficiary
        (try! (as-contract (stx-transfer? amount tx-sender beneficiary)))

        (ok true)
    )
)

;; Add an executor to an existing estate (only owner)
(define-public (add-executor (estate-id uint) (executor principal))
    (let
        (
            (estate (unwrap! (map-get? estates { estate-id: estate-id }) ERR-ESTATE-NOT-FOUND))
        )
        ;; Verify caller is estate owner
        (asserts! (is-eq tx-sender (get owner estate)) ERR-NOT-AUTHORIZED)

        ;; Add executor
        (map-set executors
            { estate-id: estate-id, executor: executor }
            { authorized: true }
        )

        (ok true)
    )
)

;; Add a beneficiary to an existing estate (only owner)
(define-public (add-beneficiary (estate-id uint) (beneficiary principal))
    (let
        (
            (estate (unwrap! (map-get? estates { estate-id: estate-id }) ERR-ESTATE-NOT-FOUND))
        )
        ;; Verify caller is estate owner
        (asserts! (is-eq tx-sender (get owner estate)) ERR-NOT-AUTHORIZED)

        ;; Add beneficiary
        (map-set beneficiaries
            { estate-id: estate-id, beneficiary: beneficiary }
            { authorized: true }
        )

        (ok true)
    )
)

;; Deactivate an estate (only owner)
(define-public (deactivate-estate (estate-id uint))
    (let
        (
            (estate (unwrap! (map-get? estates { estate-id: estate-id }) ERR-ESTATE-NOT-FOUND))
        )
        ;; Verify caller is estate owner
        (asserts! (is-eq tx-sender (get owner estate)) ERR-NOT-AUTHORIZED)

        ;; Deactivate estate
        (map-set estates
            { estate-id: estate-id }
            (merge estate { active: false })
        )

        (ok true)
    )
)

;; read only functions

;; Get estate details
(define-read-only (get-estate (estate-id uint))
    (map-get? estates { estate-id: estate-id })
)

;; Check if address is an executor for an estate
(define-read-only (is-executor (estate-id uint) (executor principal))
    (default-to false
        (get authorized (map-get? executors { estate-id: estate-id, executor: executor }))
    )
)

;; Check if address is a beneficiary for an estate
(define-read-only (is-beneficiary (estate-id uint) (beneficiary principal))
    (default-to false
        (get authorized (map-get? beneficiaries { estate-id: estate-id, beneficiary: beneficiary }))
    )
)

;; Get withdrawal request details
(define-read-only (get-withdrawal (withdrawal-id uint))
    (map-get? withdrawal-requests { withdrawal-id: withdrawal-id })
)

;; Check if an executor has approved a withdrawal
(define-read-only (has-approved (withdrawal-id uint) (executor principal))
    (default-to false
        (get approved (map-get? withdrawal-approvals { withdrawal-id: withdrawal-id, executor: executor }))
    )
)

;; Get current estate nonce
(define-read-only (get-estate-nonce)
    (var-get estate-nonce)
)

;; Get current withdrawal nonce
(define-read-only (get-withdrawal-nonce)
    (var-get withdrawal-nonce)
)

;; private functions

;; Helper to add executor during estate creation
(define-private (add-executor-helper (executor principal) (estate-id uint))
    (begin
        (map-set executors
            { estate-id: estate-id, executor: executor }
            { authorized: true }
        )
        estate-id
    )
)

;; Helper to add beneficiary during estate creation
(define-private (add-beneficiary-helper (beneficiary principal) (estate-id uint))
    (begin
        (map-set beneficiaries
            { estate-id: estate-id, beneficiary: beneficiary }
            { authorized: true }
        )
        estate-id
    )
)
