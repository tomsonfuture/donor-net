;; DonorNet - Blockchain Philanthropy Tracker
;; A transparent donation tracking system that verifies charitable fund usage
;; Built for accountability, transparency, and donor confidence

;; ================================
;; CONSTANTS
;; ================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-ORGANIZATION-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-DONATION-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-REGISTERED (err u105))
(define-constant ERR-INVALID-RECIPIENT (err u106))
(define-constant ERR-ALLOCATION-NOT-FOUND (err u107))
(define-constant ERR-INVALID-ORGANIZATION (err u108))

;; Minimum donation amount (0.1 STX in microSTX)
(define-constant MIN-DONATION-AMOUNT u100000)

;; Maximum description length
(define-constant MAX-DESCRIPTION-LENGTH u500)

;; Contract deployer
(define-constant CONTRACT-OWNER tx-sender)

;; ================================
;; DATA STRUCTURES
;; ================================

;; Organization registration data
(define-map organizations
  { org-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 500),
    owner: principal,
    total-received: uint,
    total-allocated: uint,
    verified: bool,
    registration-height: uint
  }
)

;; Donation records
(define-map donations
  { donation-id: uint }
  {
    donor: principal,
    recipient-org: uint,
    amount: uint,
    purpose: (string-ascii 200),
    timestamp: uint,
    allocated: uint,
    status: (string-ascii 20)
  }
)

;; Fund allocation records
(define-map allocations
  { allocation-id: uint }
  {
    org-id: uint,
    donation-id: uint,
    project-name: (string-ascii 200),
    amount: uint,
    timestamp: uint,
    status: (string-ascii 20)
  }
)

;; Impact reports
(define-map impact-reports
  { report-id: uint }
  {
    org-id: uint,
    allocation-id: uint,
    description: (string-ascii 500),
    timestamp: uint,
    verified: bool,
    reporter: principal
  }
)

;; Organization lookup by owner
(define-map org-by-owner
  { owner: principal }
  { org-id: uint }
)

;; ================================
;; STATE VARIABLES
;; ================================

;; Auto-incrementing IDs
(define-data-var next-org-id uint u1)
(define-data-var next-donation-id uint u1)
(define-data-var next-allocation-id uint u1)
(define-data-var next-report-id uint u1)

;; Platform statistics
(define-data-var total-organizations uint u0)
(define-data-var total-donations-count uint u0)
(define-data-var total-donated-amount uint u0)
(define-data-var total-allocated-amount uint u0)

;; ================================
;; PRIVATE FUNCTIONS
;; ================================

;; Check if caller is organization owner
(define-private (is-organization-owner (org-id uint) (caller principal))
  (match (map-get? organizations { org-id: org-id })
    org-data (is-eq (get owner org-data) caller)
    false
  )
)

;; Validate string length
(define-private (is-valid-string-length (str (string-ascii 500)) (max-len uint))
  (<= (len str) max-len)
)

;; Get organization by ID with validation
(define-private (get-organization-or-fail (org-id uint))
  (ok (unwrap! (map-get? organizations { org-id: org-id }) ERR-ORGANIZATION-NOT-FOUND))
)

;; Update organization totals
(define-private (update-org-received (org-id uint) (amount uint))
  (match (map-get? organizations { org-id: org-id })
    org-data
      (map-set organizations
        { org-id: org-id }
        (merge org-data { total-received: (+ (get total-received org-data) amount) })
      )
    false
  )
)

(define-private (update-org-allocated (org-id uint) (amount uint))
  (match (map-get? organizations { org-id: org-id })
    org-data
      (map-set organizations
        { org-id: org-id }
        (merge org-data { total-allocated: (+ (get total-allocated org-data) amount) })
      )
    false
  )
)

;; ================================
;; PUBLIC FUNCTIONS
;; ================================

;; Register a new charitable organization
(define-public (register-organization (name (string-ascii 100)) (description (string-ascii 500)))
  (let
    (
      (org-id (var-get next-org-id))
      (caller tx-sender)
    )
    ;; Validation checks
    (asserts! (is-valid-string-length name u100) ERR-INVALID-ORGANIZATION)
    (asserts! (is-valid-string-length description u500) ERR-INVALID-ORGANIZATION)
    (asserts! (is-none (map-get? org-by-owner { owner: caller })) ERR-ALREADY-REGISTERED)
    
    ;; Register the organization
    (map-set organizations
      { org-id: org-id }
      {
        name: name,
        description: description,
        owner: caller,
        total-received: u0,
        total-allocated: u0,
        verified: false,
        registration-height: stacks-block-height
      }
    )
    
    ;; Create lookup entry
    (map-set org-by-owner { owner: caller } { org-id: org-id })
    
    ;; Update counters
    (var-set next-org-id (+ org-id u1))
    (var-set total-organizations (+ (var-get total-organizations) u1))
    
    ;; Return organization ID
    (ok org-id)
  )
)

;; Make a donation to a registered organization
(define-public (make-donation (recipient-org uint) (amount uint) (purpose (string-ascii 200)))
  (let
    (
      (donation-id (var-get next-donation-id))
      (donor tx-sender)
    )
    ;; Validation checks
    (asserts! (>= amount MIN-DONATION-AMOUNT) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-string-length purpose u200) ERR-INVALID-AMOUNT)
    (try! (get-organization-or-fail recipient-org))
    
    ;; Transfer STX from donor to contract
    (try! (stx-transfer? amount donor (as-contract tx-sender)))
    
    ;; Record the donation
    (map-set donations
      { donation-id: donation-id }
      {
        donor: donor,
        recipient-org: recipient-org,
        amount: amount,
        purpose: purpose,
        timestamp: stacks-block-height,
        allocated: u0,
        status: "active"
      }
    )
    
    ;; Update organization totals
    (update-org-received recipient-org amount)
    
    ;; Update global statistics
    (var-set next-donation-id (+ donation-id u1))
    (var-set total-donations-count (+ (var-get total-donations-count) u1))
    (var-set total-donated-amount (+ (var-get total-donated-amount) amount))
    
    ;; Return donation ID
    (ok donation-id)
  )
)

;; Allocate funds from donations to specific projects
(define-public (allocate-funds (donation-id uint) (project-name (string-ascii 200)) (amount uint))
  (let
    (
      (allocation-id (var-get next-allocation-id))
      (caller tx-sender)
      (donation (unwrap! (map-get? donations { donation-id: donation-id }) ERR-DONATION-NOT-FOUND))
      (org-id (get recipient-org donation))
    )
    ;; Validation checks
    (asserts! (is-organization-owner org-id caller) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-valid-string-length project-name u200) ERR-INVALID-AMOUNT)
    (asserts! (<= (+ (get allocated donation) amount) (get amount donation)) ERR-INSUFFICIENT-FUNDS)
    
    ;; Create allocation record
    (map-set allocations
      { allocation-id: allocation-id }
      {
        org-id: org-id,
        donation-id: donation-id,
        project-name: project-name,
        amount: amount,
        timestamp: stacks-block-height,
        status: "allocated"
      }
    )
    
    ;; Update donation allocated amount
    (map-set donations
      { donation-id: donation-id }
      (merge donation { allocated: (+ (get allocated donation) amount) })
    )
    
    ;; Update organization allocated total
    (update-org-allocated org-id amount)
    
    ;; Update global statistics
    (var-set next-allocation-id (+ allocation-id u1))
    (var-set total-allocated-amount (+ (var-get total-allocated-amount) amount))
    
    ;; Return allocation ID
    (ok allocation-id)
  )
)

;; Submit an impact report for allocated funds
(define-public (submit-impact-report (allocation-id uint) (description (string-ascii 500)))
  (let
    (
      (report-id (var-get next-report-id))
      (caller tx-sender)
      (allocation (unwrap! (map-get? allocations { allocation-id: allocation-id }) ERR-ALLOCATION-NOT-FOUND))
      (org-id (get org-id allocation))
    )
    ;; Validation checks
    (asserts! (is-organization-owner org-id caller) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-string-length description u500) ERR-INVALID-AMOUNT)
    
    ;; Create impact report
    (map-set impact-reports
      { report-id: report-id }
      {
        org-id: org-id,
        allocation-id: allocation-id,
        description: description,
        timestamp: stacks-block-height,
        verified: false,
        reporter: caller
      }
    )
    
    ;; Update allocation status
    (map-set allocations
      { allocation-id: allocation-id }
      (merge allocation { status: "reported" })
    )
    
    ;; Update counter
    (var-set next-report-id (+ report-id u1))
    
    ;; Return report ID
    (ok report-id)
  )
)

;; Verify an organization (admin function)
(define-public (verify-organization (org-id uint))
  (let
    (
      (caller tx-sender)
      (org-data (unwrap! (map-get? organizations { org-id: org-id }) ERR-ORGANIZATION-NOT-FOUND))
    )
    ;; Only contract owner can verify
    (asserts! (is-eq caller CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    ;; Update verification status
    (map-set organizations
      { org-id: org-id }
      (merge org-data { verified: true })
    )
    
    (ok true)
  )
)

;; ================================
;; READ-ONLY FUNCTIONS
;; ================================

;; Get organization details
(define-read-only (get-organization (org-id uint))
  (map-get? organizations { org-id: org-id })
)

;; Get donation details
(define-read-only (get-donation (donation-id uint))
  (map-get? donations { donation-id: donation-id })
)

;; Get allocation details
(define-read-only (get-allocation (allocation-id uint))
  (map-get? allocations { allocation-id: allocation-id })
)

;; Get impact report details
(define-read-only (get-impact-report (report-id uint))
  (map-get? impact-reports { report-id: report-id })
)

;; Get organization ID by owner
(define-read-only (get-organization-by-owner (owner principal))
  (map-get? org-by-owner { owner: owner })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-organizations: (var-get total-organizations),
    total-donations: (var-get total-donations-count),
    total-donated: (var-get total-donated-amount),
    total-allocated: (var-get total-allocated-amount),
    unallocated: (- (var-get total-donated-amount) (var-get total-allocated-amount))
  }
)

;; Verify donation usage and allocation
(define-read-only (verify-donation-usage (donation-id uint))
  (match (map-get? donations { donation-id: donation-id })
    donation-data
      (ok {
        donation-amount: (get amount donation-data),
        allocated-amount: (get allocated donation-data),
        unallocated: (- (get amount donation-data) (get allocated donation-data)),
        allocation-percentage: (if (> (get amount donation-data) u0)
          (/ (* (get allocated donation-data) u100) (get amount donation-data))
          u0
        ),
        status: (get status donation-data)
      })
    ERR-DONATION-NOT-FOUND
  )
)

;; Get organization financial summary
(define-read-only (get-org-financial-summary (org-id uint))
  (match (map-get? organizations { org-id: org-id })
    org-data
      (ok {
        total-received: (get total-received org-data),
        total-allocated: (get total-allocated org-data),
        unallocated: (- (get total-received org-data) (get total-allocated org-data)),
        allocation-rate: (if (> (get total-received org-data) u0)
          (/ (* (get total-allocated org-data) u100) (get total-received org-data))
          u0
        ),
        verified: (get verified org-data)
      })
    ERR-ORGANIZATION-NOT-FOUND
  )
)
