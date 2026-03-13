;; Local Governance Transparency Portal
;; A smart contract for tracking municipal budgets, projects, and spending

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-found (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-budget (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-invalid-year (err u107))
(define-constant err-invalid-department (err u108))

;; Project status codes
(define-constant status-proposed u1)
(define-constant status-approved u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)

;; Data Variables
(define-data-var municipality-name (string-ascii 100) "")
(define-data-var municipality-code (string-ascii 20) "")
(define-data-var governance-initialized bool false)
(define-data-var total-budgets uint u0)
(define-data-var total-projects uint u0)
(define-data-var total-spending-records uint u0)

;; Data Maps

;; Authorized officials who can create budgets and record spending
(define-map authorized-officials principal bool)

;; Budgets by fiscal year and department
(define-map budgets
  { fiscal-year: uint, department: (string-ascii 50) }
  {
    total-allocated: uint,
    amount-spent: uint,
    created-by: principal,
    created-at: uint,
    last-updated: uint
  }
)

;; Projects tracking
(define-map projects
  uint
  {
    project-id: uint,
    name: (string-ascii 200),
    department: (string-ascii 50),
    fiscal-year: uint,
    budgeted-amount: uint,
    actual-spent: uint,
    status: uint,
    start-date: uint,
    end-date: uint,
    description: (string-utf8 500),
    created-by: principal,
    created-at: uint
  }
)

;; Spending records
(define-map spending-records
  uint
  {
    record-id: uint,
    amount: uint,
    department: (string-ascii 50),
    project-id: (optional uint),
    fiscal-year: uint,
    vendor: (string-ascii 100),
    category: (string-ascii 50),
    payment-date: uint,
    description: (string-utf8 300),
    recorded-by: principal,
    recorded-at: uint
  }
)

;; Department budgets summary
(define-map department-totals
  { fiscal-year: uint, department: (string-ascii 50) }
  { total-budget: uint, total-spent: uint }
)

;; Project counts by department
(define-map department-project-counts
  { fiscal-year: uint, department: (string-ascii 50) }
  uint
)

;; Private Functions

(define-private (is-authorized)
  (or 
    (is-eq tx-sender contract-owner)
    (default-to false (map-get? authorized-officials tx-sender))
  )
)

(define-private (validate-status (status uint))
  (or
    (is-eq status status-proposed)
    (or (is-eq status status-approved)
      (or (is-eq status status-in-progress)
        (or (is-eq status status-completed)
          (is-eq status status-cancelled)
        )
      )
    )
  )
)

;; Read-only Functions

(define-read-only (get-municipality-info)
  {
    name: (var-get municipality-name),
    code: (var-get municipality-code),
    initialized: (var-get governance-initialized)
  }
)

(define-read-only (is-official-authorized (official principal))
  (or
    (is-eq official contract-owner)
    (default-to false (map-get? authorized-officials official))
  )
)

(define-read-only (get-budget-details (fiscal-year uint) (department (string-ascii 50)))
  (map-get? budgets { fiscal-year: fiscal-year, department: department })
)

(define-read-only (get-budget-balance (fiscal-year uint) (department (string-ascii 50)))
  (match (map-get? budgets { fiscal-year: fiscal-year, department: department })
    budget-data
    (ok (- (get total-allocated budget-data) (get amount-spent budget-data)))
    err-not-found
  )
)

(define-read-only (get-project-details (project-id uint))
  (map-get? projects project-id)
)

(define-read-only (get-spending-record (record-id uint))
  (map-get? spending-records record-id)
)

(define-read-only (get-department-summary (fiscal-year uint) (department (string-ascii 50)))
  (map-get? department-totals { fiscal-year: fiscal-year, department: department })
)

(define-read-only (get-department-project-count (fiscal-year uint) (department (string-ascii 50)))
  (default-to u0 (map-get? department-project-counts { fiscal-year: fiscal-year, department: department }))
)

(define-read-only (get-total-budgets)
  (ok (var-get total-budgets))
)

(define-read-only (get-total-projects)
  (ok (var-get total-projects))
)

(define-read-only (get-total-spending-records)
  (ok (var-get total-spending-records))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Public Functions

;; Initialize governance system
(define-public (initialize-governance (name (string-ascii 100)) (code (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get governance-initialized)) err-already-exists)
    (var-set municipality-name name)
    (var-set municipality-code code)
    (var-set governance-initialized true)
    (ok true)
  )
)

;; Add authorized official
(define-public (add-authorized-official (official principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-officials official true))
  )
)

;; Remove authorized official
(define-public (remove-authorized-official (official principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-officials official))
  )
)

;; Update municipality information
(define-public (update-municipality-info (name (string-ascii 100)) (code (string-ascii 20)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (var-get governance-initialized) err-not-found)
    (var-set municipality-name name)
    (var-set municipality-code code)
    (ok true)
  )
)

;; Create or update budget for a department
(define-public (create-budget (fiscal-year uint) (department (string-ascii 50)) (allocated-amount uint))
  (begin
    (asserts! (is-authorized) err-not-authorized)
    (asserts! (> fiscal-year u2020) err-invalid-year)
    (asserts! (> allocated-amount u0) err-invalid-amount)
    (asserts! (> (len department) u0) err-invalid-department)
    
    (match (map-get? budgets { fiscal-year: fiscal-year, department: department })
      existing-budget
      ;; Update existing budget
      (begin
        (map-set budgets
          { fiscal-year: fiscal-year, department: department }
          (merge existing-budget {
            total-allocated: allocated-amount,
            last-updated: stacks-block-height
          })
        )
        (ok true)
      )
      ;; Create new budget
      (begin
        (map-set budgets
          { fiscal-year: fiscal-year, department: department }
          {
            total-allocated: allocated-amount,
            amount-spent: u0,
            created-by: tx-sender,
            created-at: stacks-block-height,
            last-updated: stacks-block-height
          }
        )
        (var-set total-budgets (+ (var-get total-budgets) u1))
        (ok true)
      )
    )
  )
)

;; Register a new municipal project
(define-public (register-project
  (name (string-ascii 200))
  (department (string-ascii 50))
  (fiscal-year uint)
  (budgeted-amount uint)
  (start-date uint)
  (end-date uint)
  (description (string-utf8 500))
  )
  (let
    (
      (new-project-id (+ (var-get total-projects) u1))
    )
    (asserts! (is-authorized) err-not-authorized)
    (asserts! (> budgeted-amount u0) err-invalid-amount)
    (asserts! (> (len name) u0) err-not-found)
    (asserts! (> (len department) u0) err-invalid-department)
    
    ;; Verify budget exists
    (match (map-get? budgets { fiscal-year: fiscal-year, department: department })
      budget-data
      (begin
        (map-set projects
          new-project-id
          {
            project-id: new-project-id,
            name: name,
            department: department,
            fiscal-year: fiscal-year,
            budgeted-amount: budgeted-amount,
            actual-spent: u0,
            status: status-proposed,
            start-date: start-date,
            end-date: end-date,
            description: description,
            created-by: tx-sender,
            created-at: stacks-block-height
          }
        )
        (var-set total-projects new-project-id)
        
        ;; Update department project count
        (map-set department-project-counts
          { fiscal-year: fiscal-year, department: department }
          (+ (get-department-project-count fiscal-year department) u1)
        )
        (ok new-project-id)
      )
      err-not-found
    )
  )
)

;; Update project status
(define-public (update-project-status (project-id uint) (new-status uint))
  (begin
    (asserts! (is-authorized) err-not-authorized)
    (asserts! (validate-status new-status) err-invalid-status)
    
    (match (map-get? projects project-id)
      project-data
      (begin
        (map-set projects
          project-id
          (merge project-data { status: new-status })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Record spending transaction
(define-public (record-spending
  (amount uint)
  (department (string-ascii 50))
  (project-id (optional uint))
  (fiscal-year uint)
  (vendor (string-ascii 100))
  (category (string-ascii 50))
  (payment-date uint)
  (description (string-utf8 300))
  )
  (let
    (
      (new-record-id (+ (var-get total-spending-records) u1))
    )
    (asserts! (is-authorized) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Verify budget exists and has sufficient funds
    (match (map-get? budgets { fiscal-year: fiscal-year, department: department })
      budget-data
      (let
        (
          (new-spent (+ (get amount-spent budget-data) amount))
        )
        (asserts! (<= new-spent (get total-allocated budget-data)) err-insufficient-budget)
        
        ;; Update budget spent amount
        (map-set budgets
          { fiscal-year: fiscal-year, department: department }
          (merge budget-data {
            amount-spent: new-spent,
            last-updated: stacks-block-height
          })
        )
        
        ;; Create spending record
        (map-set spending-records
          new-record-id
          {
            record-id: new-record-id,
            amount: amount,
            department: department,
            project-id: project-id,
            fiscal-year: fiscal-year,
            vendor: vendor,
            category: category,
            payment-date: payment-date,
            description: description,
            recorded-by: tx-sender,
            recorded-at: stacks-block-height
          }
        )
        
        ;; Update project spending if applicable
        (match project-id
          pid
          (match (map-get? projects pid)
            project-data
            (map-set projects
              pid
              (merge project-data {
                actual-spent: (+ (get actual-spent project-data) amount)
              })
            )
            true
          )
          true
        )
        
        ;; Update department totals
        (match (map-get? department-totals { fiscal-year: fiscal-year, department: department })
          dept-totals
          (map-set department-totals
            { fiscal-year: fiscal-year, department: department }
            {
              total-budget: (get total-budget dept-totals),
              total-spent: (+ (get total-spent dept-totals) amount)
            }
          )
          (map-set department-totals
            { fiscal-year: fiscal-year, department: department }
            {
              total-budget: (get total-allocated budget-data),
              total-spent: amount
            }
          )
        )
        
        (var-set total-spending-records new-record-id)
        (ok new-record-id)
      )
      err-not-found
    )
  )
)

;; Record project expense (specialized spending for projects)
(define-public (record-project-expense
  (project-id uint)
  (amount uint)
  (vendor (string-ascii 100))
  (category (string-ascii 50))
  (payment-date uint)
  (description (string-utf8 300))
  )
  (match (map-get? projects project-id)
    project-data
    (record-spending
      amount
      (get department project-data)
      (some project-id)
      (get fiscal-year project-data)
      vendor
      category
      payment-date
      description
    )
    err-not-found
  )
)

;; Update budget allocation (adjust existing budget)
(define-public (update-budget-allocation (fiscal-year uint) (department (string-ascii 50)) (new-amount uint))
  (begin
    (asserts! (is-authorized) err-not-authorized)
    (asserts! (> new-amount u0) err-invalid-amount)
    
    (match (map-get? budgets { fiscal-year: fiscal-year, department: department })
      budget-data
      (begin
        ;; Ensure new allocation covers already spent amount
        (asserts! (>= new-amount (get amount-spent budget-data)) err-invalid-amount)
        (map-set budgets
          { fiscal-year: fiscal-year, department: department }
          (merge budget-data {
            total-allocated: new-amount,
            last-updated: stacks-block-height
          })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; title: governance-portal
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

