;; Tenant Coordinator Smart Contract
;; Manages tenant application screening, lease management, communication logging, and document storage

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-lease-active (err u105))
(define-constant err-invalid-score (err u106))

;; Application status types
(define-constant STATUS-PENDING u0)
(define-constant STATUS-APPROVED u1)
(define-constant STATUS-REJECTED u2)
(define-constant STATUS-WITHDRAWN u3)

;; Lease status types
(define-constant LEASE-ACTIVE u1)
(define-constant LEASE-TERMINATED u2)
(define-constant LEASE-EXPIRED u3)

;; Data Variables
(define-data-var application-nonce uint u0)
(define-data-var lease-nonce uint u0)
(define-data-var communication-nonce uint u0)
(define-data-var document-nonce uint u0)

;; Data Maps

;; Tenant applications with screening details
(define-map applications
  { application-id: uint }
  {
    applicant: principal,
    property-id: uint,
    application-date: uint,
    credit-score: uint,
    income: uint,
    references: uint,
    screening-score: uint,
    status: uint,
    reviewed-by: (optional principal),
    review-date: (optional uint)
  }
)

;; Lease agreements
(define-map leases
  { lease-id: uint }
  {
    tenant: principal,
    property-id: uint,
    monthly-rent: uint,
    security-deposit: uint,
    start-date: uint,
    end-date: uint,
    status: uint,
    created-by: principal,
    termination-date: (optional uint),
    termination-reason: (optional (string-ascii 256))
  }
)

;; Communication logs between tenants and managers
(define-map communications
  { comm-id: uint }
  {
    lease-id: uint,
    sender: principal,
    recipient: principal,
    timestamp: uint,
    subject: (string-ascii 128),
    message-hash: (buff 32),
    category: (string-ascii 32)
  }
)

;; Document storage references
(define-map documents
  { doc-id: uint }
  {
    lease-id: uint,
    document-type: (string-ascii 64),
    document-hash: (buff 32),
    uploaded-by: principal,
    upload-date: uint,
    description: (string-ascii 256)
  }
)

;; Tenant to active lease mapping
(define-map tenant-lease-map
  { tenant: principal }
  { lease-id: uint }
)

;; Property manager authorization
(define-map property-managers
  { manager: principal }
  { authorized: bool }
)

;; Read-only functions

(define-read-only (get-application (application-id uint))
  (map-get? applications { application-id: application-id })
)

(define-read-only (get-lease (lease-id uint))
  (map-get? leases { lease-id: lease-id })
)

(define-read-only (get-tenant-lease (tenant principal))
  (map-get? tenant-lease-map { tenant: tenant })
)

(define-read-only (get-communication (comm-id uint))
  (map-get? communications { comm-id: comm-id })
)

(define-read-only (get-document (doc-id uint))
  (map-get? documents { doc-id: doc-id })
)

(define-read-only (is-property-manager (manager principal))
  (default-to false (get authorized (map-get? property-managers { manager: manager })))
)

(define-read-only (get-application-count)
  (var-get application-nonce)
)

(define-read-only (get-lease-count)
  (var-get lease-nonce)
)

;; Private functions

(define-private (calculate-screening-score (credit-score uint) (income uint) (references uint))
  (let
    (
      (credit-weight (/ (* credit-score u40) u850))  ;; 40% weight, max credit 850
      (income-weight (if (>= income u50000) u35 (/ (* income u35) u50000)))  ;; 35% weight
      (reference-weight (* references u5))  ;; 5% per reference, max 5 references = 25%
    )
    (+ credit-weight (+ income-weight (if (> reference-weight u25) u25 reference-weight)))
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

;; Submit tenant application
(define-public (submit-application (property-id uint) (credit-score uint) (income uint) (references uint))
  (let
    (
      (application-id (+ (var-get application-nonce) u1))
      (score (calculate-screening-score credit-score income references))
    )
    (asserts! (<= credit-score u850) err-invalid-score)
    (asserts! (<= references u5) err-invalid-score)
    (map-set applications
      { application-id: application-id }
      {
        applicant: tx-sender,
        property-id: property-id,
        application-date: stacks-block-height,
        credit-score: credit-score,
        income: income,
        references: references,
        screening-score: score,
        status: STATUS-PENDING,
        reviewed-by: none,
        review-date: none
      }
    )
    (var-set application-nonce application-id)
    (ok application-id)
  )
)

;; Approve or reject application (manager only)
(define-public (review-application (application-id uint) (approved bool))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) err-not-found))
    )
    (asserts! (is-property-manager tx-sender) err-unauthorized)
    (asserts! (is-eq (get status application) STATUS-PENDING) err-invalid-status)
    (ok (map-set applications
      { application-id: application-id }
      (merge application {
        status: (if approved STATUS-APPROVED STATUS-REJECTED),
        reviewed-by: (some tx-sender),
        review-date: (some stacks-block-height)
      })
    ))
  )
)

;; Create lease agreement (manager only)
(define-public (create-lease
  (tenant principal)
  (property-id uint)
  (monthly-rent uint)
  (security-deposit uint)
  (start-date uint)
  (duration uint))
  (let
    (
      (lease-id (+ (var-get lease-nonce) u1))
      (end-date (+ start-date duration))
    )
    (asserts! (is-property-manager tx-sender) err-unauthorized)
    (asserts! (is-none (map-get? tenant-lease-map { tenant: tenant })) err-lease-active)
    (map-set leases
      { lease-id: lease-id }
      {
        tenant: tenant,
        property-id: property-id,
        monthly-rent: monthly-rent,
        security-deposit: security-deposit,
        start-date: start-date,
        end-date: end-date,
        status: LEASE-ACTIVE,
        created-by: tx-sender,
        termination-date: none,
        termination-reason: none
      }
    )
    (map-set tenant-lease-map { tenant: tenant } { lease-id: lease-id })
    (var-set lease-nonce lease-id)
    (ok lease-id)
  )
)

;; Terminate lease (manager only)
(define-public (terminate-lease (lease-id uint) (reason (string-ascii 256)))
  (let
    (
      (lease (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found))
    )
    (asserts! (is-property-manager tx-sender) err-unauthorized)
    (asserts! (is-eq (get status lease) LEASE-ACTIVE) err-invalid-status)
    (map-delete tenant-lease-map { tenant: (get tenant lease) })
    (ok (map-set leases
      { lease-id: lease-id }
      (merge lease {
        status: LEASE-TERMINATED,
        termination-date: (some stacks-block-height),
        termination-reason: (some reason)
      })
    ))
  )
)

;; Log communication
(define-public (log-communication
  (lease-id uint)
  (recipient principal)
  (subject (string-ascii 128))
  (message-hash (buff 32))
  (category (string-ascii 32)))
  (let
    (
      (comm-id (+ (var-get communication-nonce) u1))
      (lease (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get tenant lease)) (is-property-manager tx-sender)) err-unauthorized)
    (map-set communications
      { comm-id: comm-id }
      {
        lease-id: lease-id,
        sender: tx-sender,
        recipient: recipient,
        timestamp: stacks-block-height,
        subject: subject,
        message-hash: message-hash,
        category: category
      }
    )
    (var-set communication-nonce comm-id)
    (ok comm-id)
  )
)

;; Store document reference
(define-public (store-document
  (lease-id uint)
  (document-type (string-ascii 64))
  (document-hash (buff 32))
  (description (string-ascii 256)))
  (let
    (
      (doc-id (+ (var-get document-nonce) u1))
      (lease (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get tenant lease)) (is-property-manager tx-sender)) err-unauthorized)
    (map-set documents
      { doc-id: doc-id }
      {
        lease-id: lease-id,
        document-type: document-type,
        document-hash: document-hash,
        uploaded-by: tx-sender,
        upload-date: stacks-block-height,
        description: description
      }
    )
    (var-set document-nonce doc-id)
    (ok doc-id)
  )
)


