;; Property Operations Smart Contract
;; Manages rent tracking, maintenance scheduling, expense recording, and tax reporting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-status (err u203))
(define-constant err-invalid-amount (err u204))
(define-constant err-already-paid (err u205))
(define-constant err-payment-overdue (err u206))

;; Payment status types
(define-constant PAYMENT-PENDING u0)
(define-constant PAYMENT-PAID u1)
(define-constant PAYMENT-LATE u2)
(define-constant PAYMENT-PARTIAL u3)

;; Maintenance priority levels
(define-constant PRIORITY-LOW u1)
(define-constant PRIORITY-MEDIUM u2)
(define-constant PRIORITY-HIGH u3)
(define-constant PRIORITY-EMERGENCY u4)

;; Maintenance status
(define-constant MAINTENANCE-OPEN u1)
(define-constant MAINTENANCE-IN-PROGRESS u2)
(define-constant MAINTENANCE-COMPLETED u3)
(define-constant MAINTENANCE-CANCELLED u4)

;; Expense categories
(define-constant EXPENSE-MAINTENANCE u1)
(define-constant EXPENSE-UTILITIES u2)
(define-constant EXPENSE-INSURANCE u3)
(define-constant EXPENSE-TAXES u4)
(define-constant EXPENSE-MANAGEMENT u5)
(define-constant EXPENSE-OTHER u6)

;; Data Variables
(define-data-var payment-nonce uint u0)
(define-data-var maintenance-nonce uint u0)
(define-data-var expense-nonce uint u0)
(define-data-var report-nonce uint u0)

;; Data Maps

;; Rent payment records
(define-map payments
  { payment-id: uint }
  {
    tenant: principal,
    property-id: uint,
    amount: uint,
    due-date: uint,
    payment-date: (optional uint),
    status: uint,
    late-fee: uint,
    payment-method: (optional (string-ascii 32)),
    transaction-hash: (optional (buff 32))
  }
)

;; Maintenance requests
(define-map maintenance-requests
  { request-id: uint }
  {
    property-id: uint,
    submitted-by: principal,
    submission-date: uint,
    priority: uint,
    status: uint,
    description: (string-ascii 512),
    assigned-to: (optional principal),
    scheduled-date: (optional uint),
    completion-date: (optional uint),
    cost: uint,
    notes: (optional (string-ascii 256))
  }
)

;; Property expenses
(define-map expenses
  { expense-id: uint }
  {
    property-id: uint,
    category: uint,
    amount: uint,
    expense-date: uint,
    description: (string-ascii 256),
    vendor: (optional (string-ascii 128)),
    receipt-hash: (optional (buff 32)),
    recorded-by: principal,
    tax-deductible: bool
  }
)

;; Tax reports
(define-map tax-reports
  { report-id: uint }
  {
    property-id: uint,
    year: uint,
    total-income: uint,
    total-expenses: uint,
    net-income: uint,
    deductible-expenses: uint,
    generated-date: uint,
    generated-by: principal,
    report-hash: (buff 32)
  }
)

;; Property manager authorization
(define-map property-managers
  { manager: principal }
  { authorized: bool }
)

;; Tenant payment tracking
(define-map tenant-payment-history
  { tenant: principal, property-id: uint }
  { total-payments: uint, last-payment-date: uint, missed-payments: uint }
)

;; Read-only functions

(define-read-only (get-payment (payment-id uint))
  (map-get? payments { payment-id: payment-id })
)

(define-read-only (get-maintenance-request (request-id uint))
  (map-get? maintenance-requests { request-id: request-id })
)

(define-read-only (get-expense (expense-id uint))
  (map-get? expenses { expense-id: expense-id })
)

(define-read-only (get-tax-report (report-id uint))
  (map-get? tax-reports { report-id: report-id })
)

(define-read-only (get-tenant-payment-history (tenant principal) (property-id uint))
  (map-get? tenant-payment-history { tenant: tenant, property-id: property-id })
)

(define-read-only (is-property-manager (manager principal))
  (default-to false (get authorized (map-get? property-managers { manager: manager })))
)

(define-read-only (get-payment-count)
  (var-get payment-nonce)
)

(define-read-only (get-maintenance-count)
  (var-get maintenance-nonce)
)

(define-read-only (get-expense-count)
  (var-get expense-nonce)
)

;; Private functions

(define-private (calculate-late-fee (amount uint) (days-late uint))
  (if (<= days-late u0)
    u0
    (/ (* amount (* days-late u5)) u1000)  ;; 0.5% per day late
  )
)

(define-private (update-payment-history (tenant principal) (property-id uint) (amount uint) (on-time bool))
  (let
    (
      (history (default-to 
        { total-payments: u0, last-payment-date: u0, missed-payments: u0 }
        (map-get? tenant-payment-history { tenant: tenant, property-id: property-id })
      ))
    )
    (map-set tenant-payment-history
      { tenant: tenant, property-id: property-id }
      {
        total-payments: (+ (get total-payments history) amount),
        last-payment-date: stacks-block-height,
        missed-payments: (if on-time (get missed-payments history) (+ (get missed-payments history) u1))
      }
    )
  )
)

;; Public functions

;; Authorize property manager (owner only)
(define-public (authorize-manager (manager principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set property-managers { manager: manager } { authorized: true }))
  )
)

;; Create payment record (manager only)
(define-public (create-payment-record
  (tenant principal)
  (property-id uint)
  (amount uint)
  (due-date uint))
  (let
    (
      (payment-id (+ (var-get payment-nonce) u1))
    )
    (asserts! (is-property-manager tx-sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set payments
      { payment-id: payment-id }
      {
        tenant: tenant,
        property-id: property-id,
        amount: amount,
        due-date: due-date,
        payment-date: none,
        status: PAYMENT-PENDING,
        late-fee: u0,
        payment-method: none,
        transaction-hash: none
      }
    )
    (var-set payment-nonce payment-id)
    (ok payment-id)
  )
)

;; Record payment (manager only)
(define-public (record-payment
  (payment-id uint)
  (payment-method (string-ascii 32))
  (transaction-hash (buff 32)))
  (let
    (
      (payment (unwrap! (map-get? payments { payment-id: payment-id }) err-not-found))
      (days-late (if (> stacks-block-height (get due-date payment)) 
                    (- stacks-block-height (get due-date payment)) 
                    u0))
      (late-fee (calculate-late-fee (get amount payment) days-late))
      (on-time (is-eq days-late u0))
    )
    (asserts! (is-property-manager tx-sender) err-unauthorized)
    (asserts! (is-eq (get status payment) PAYMENT-PENDING) err-already-paid)
    (update-payment-history (get tenant payment) (get property-id payment) (get amount payment) on-time)
    (ok (map-set payments
      { payment-id: payment-id }
      (merge payment {
        payment-date: (some stacks-block-height),
        status: (if on-time PAYMENT-PAID PAYMENT-LATE),
        late-fee: late-fee,
        payment-method: (some payment-method),
        transaction-hash: (some transaction-hash)
      })
    ))
  )
)

;; Create maintenance request
(define-public (create-maintenance-request
  (property-id uint)
  (priority uint)
  (description (string-ascii 512)))
  (let
    (
      (request-id (+ (var-get maintenance-nonce) u1))
    )
    (asserts! (or (is-eq priority PRIORITY-LOW) 
                  (is-eq priority PRIORITY-MEDIUM) 
                  (is-eq priority PRIORITY-HIGH) 
                  (is-eq priority PRIORITY-EMERGENCY)) 
              err-invalid-status)
    (map-set maintenance-requests
      { request-id: request-id }
      {
        property-id: property-id,
        submitted-by: tx-sender,
        submission-date: stacks-block-height,
        priority: priority,
        status: MAINTENANCE-OPEN,
        description: description,
        assigned-to: none,
        scheduled-date: none,
        completion-date: none,
        cost: u0,
        notes: none
      }
    )
    (var-set maintenance-nonce request-id)
    (ok request-id)
  )
)

;; Update maintenance request (manager only)
(define-public (update-maintenance-request
  (request-id uint)
  (status uint)
  (assigned-to (optional principal))
  (scheduled-date (optional uint))
  (cost uint)
  (notes (optional (string-ascii 256))))
  (let
    (
      (request (unwrap! (map-get? maintenance-requests { request-id: request-id }) err-not-found))
    )
    (asserts! (is-property-manager tx-sender) err-unauthorized)
    (ok (map-set maintenance-requests
      { request-id: request-id }
      (merge request {
        status: status,
        assigned-to: assigned-to,
        scheduled-date: scheduled-date,
        completion-date: (if (is-eq status MAINTENANCE-COMPLETED) (some stacks-block-height) none),
        cost: cost,
        notes: notes
      })
    ))
  )
)

;; Record expense (manager only)
(define-public (record-expense
  (property-id uint)
  (category uint)
  (amount uint)
  (description (string-ascii 256))
  (vendor (optional (string-ascii 128)))
  (receipt-hash (optional (buff 32)))
  (tax-deductible bool))
  (let
    (
      (expense-id (+ (var-get expense-nonce) u1))
    )
    (asserts! (is-property-manager tx-sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set expenses
      { expense-id: expense-id }
      {
        property-id: property-id,
        category: category,
        amount: amount,
        expense-date: stacks-block-height,
        description: description,
        vendor: vendor,
        receipt-hash: receipt-hash,
        recorded-by: tx-sender,
        tax-deductible: tax-deductible
      }
    )
    (var-set expense-nonce expense-id)
    (ok expense-id)
  )
)

;; Generate tax report (manager only)
(define-public (generate-tax-report
  (property-id uint)
  (year uint)
  (total-income uint)
  (total-expenses uint)
  (deductible-expenses uint)
  (report-hash (buff 32)))
  (let
    (
      (report-id (+ (var-get report-nonce) u1))
      (net-income (- total-income total-expenses))
    )
    (asserts! (is-property-manager tx-sender) err-unauthorized)
    (map-set tax-reports
      { report-id: report-id }
      {
        property-id: property-id,
        year: year,
        total-income: total-income,
        total-expenses: total-expenses,
        net-income: net-income,
        deductible-expenses: deductible-expenses,
        generated-date: stacks-block-height,
        generated-by: tx-sender,
        report-hash: report-hash
      }
    )
    (var-set report-nonce report-id)
    (ok report-id)
  )
)

;; title: property-operations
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

