;; School Fee Payment System
;; A transparent blockchain-based platform for managing school fee payments
;; Parents can pay fees and track fund usage, schools can manage collections transparently

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-school-exists (err u102))
(define-constant err-school-not-found (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-payment-exists (err u106))
(define-constant err-payment-not-found (err u107))
(define-constant err-school-inactive (err u108))
(define-constant err-invalid-category (err u109))
(define-constant err-invalid-student (err u110))

;; Data Variables
(define-data-var admin principal contract-owner)
(define-data-var total-schools uint u0)
(define-data-var total-payments uint u0)
(define-data-var system-paused bool false)

;; Data Maps

;; School registry with detailed information
(define-map schools
  principal
  {
    name: (string-ascii 100),
    registration-number: (string-ascii 50),
    active: bool,
    total-collected: uint,
    total-withdrawn: uint,
    registration-block: uint,
    authorized-by: principal
  }
)

;; Fee categories defined by each school
(define-map fee-categories
  { school: principal, category-id: uint }
  {
    name: (string-ascii 50),
    amount: uint,
    active: bool
  }
)

;; Student records linked to schools
(define-map students
  { school: principal, student-id: (string-ascii 50) }
  {
    name: (string-ascii 100),
    parent: principal,
    total-paid: uint,
    total-due: uint,
    enrolled-block: uint,
    active: bool
  }
)

;; Payment records with full details
(define-map payments
  uint
  {
    school: principal,
    student-id: (string-ascii 50),
    parent: principal,
    amount: uint,
    category-id: uint,
    payment-block: uint,
    academic-term: (string-ascii 20),
    status: (string-ascii 20),
    notes: (string-ascii 200)
  }
)

;; Payment tracking per student per term
(define-map student-payments
  { school: principal, student-id: (string-ascii 50), term: (string-ascii 20) }
  {
    total-paid: uint,
    payment-count: uint,
    last-payment-block: uint
  }
)

;; Withdrawal records for transparency
(define-map withdrawals
  { school: principal, withdrawal-id: uint }
  {
    amount: uint,
    category-id: uint,
    purpose: (string-ascii 200),
    withdrawn-block: uint,
    recipient: principal
  }
)

;; School withdrawal counter
(define-map school-withdrawal-count principal uint)

;; Category balance tracking
(define-map category-balances
  { school: principal, category-id: uint }
  uint
)

;; School category counter
(define-map school-category-count principal uint)

;; Read-only functions

(define-read-only (get-admin)
  (var-get admin)
)

(define-read-only (is-system-paused)
  (var-get system-paused)
)

(define-read-only (get-school-info (school principal))
  (map-get? schools school)
)

(define-read-only (get-total-schools)
  (var-get total-schools)
)

(define-read-only (get-total-payments)
  (var-get total-payments)
)

(define-read-only (get-fee-category (school principal) (category-id uint))
  (map-get? fee-categories { school: school, category-id: category-id })
)

(define-read-only (get-student-info (school principal) (student-id (string-ascii 50)))
  (map-get? students { school: school, student-id: student-id })
)

(define-read-only (get-payment-info (payment-id uint))
  (map-get? payments payment-id)
)

(define-read-only (get-student-term-payments (school principal) (student-id (string-ascii 50)) (term (string-ascii 20)))
  (map-get? student-payments { school: school, student-id: student-id, term: term })
)

(define-read-only (get-withdrawal-info (school principal) (withdrawal-id uint))
  (map-get? withdrawals { school: school, withdrawal-id: withdrawal-id })
)

(define-read-only (get-category-balance (school principal) (category-id uint))
  (default-to u0 (map-get? category-balances { school: school, category-id: category-id }))
)

(define-read-only (get-school-available-balance (school principal))
  (match (map-get? schools school)
    school-data
    (ok (- (get total-collected school-data) (get total-withdrawn school-data)))
    err-school-not-found
  )
)

(define-read-only (get-withdrawal-count (school principal))
  (default-to u0 (map-get? school-withdrawal-count school))
)

(define-read-only (get-category-count (school principal))
  (default-to u0 (map-get? school-category-count school))
)

;; Private functions

(define-private (is-admin (caller principal))
  (is-eq caller (var-get admin))
)

(define-private (is-school-active (school principal))
  (match (map-get? schools school)
    school-data (get active school-data)
    false
  )
)

;; Public functions

;; Administrative functions

(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (var-set admin new-admin)
    (ok true)
  )
)

(define-public (toggle-system-pause)
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (var-set system-paused (not (var-get system-paused)))
    (ok (var-get system-paused))
  )
)

(define-public (register-school (school principal) (name (string-ascii 100)) (reg-number (string-ascii 50)))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (asserts! (is-none (map-get? schools school)) err-school-exists)
    (map-set schools school {
      name: name,
      registration-number: reg-number,
      active: true,
      total-collected: u0,
      total-withdrawn: u0,
      registration-block: burn-block-height,
      authorized-by: tx-sender
    })
    (var-set total-schools (+ (var-get total-schools) u1))
    (ok true)
  )
)

(define-public (toggle-school-status (school principal))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (match (map-get? schools school)
      school-data
      (begin
        (map-set schools school (merge school-data { active: (not (get active school-data)) }))
        (ok (not (get active school-data)))
      )
      err-school-not-found
    )
  )
)

;; School management functions

(define-public (create-fee-category (name (string-ascii 50)) (amount uint))
  (let
    (
      (school tx-sender)
      (current-count (get-category-count school))
      (new-category-id (+ current-count u1))
    )
    (asserts! (not (var-get system-paused)) err-not-authorized)
    (asserts! (is-school-active school) err-school-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set fee-categories
      { school: school, category-id: new-category-id }
      {
        name: name,
        amount: amount,
        active: true
      }
    )
    (map-set school-category-count school new-category-id)
    (ok new-category-id)
  )
)

(define-public (update-fee-category (category-id uint) (new-amount uint))
  (let
    (
      (school tx-sender)
    )
    (asserts! (is-school-active school) err-school-inactive)
    (asserts! (> new-amount u0) err-invalid-amount)
    (match (map-get? fee-categories { school: school, category-id: category-id })
      category-data
      (begin
        (map-set fee-categories
          { school: school, category-id: category-id }
          (merge category-data { amount: new-amount })
        )
        (ok true)
      )
      err-invalid-category
    )
  )
)

(define-public (enroll-student (student-id (string-ascii 50)) (student-name (string-ascii 100)) (parent principal) (total-due uint))
  (let
    (
      (school tx-sender)
    )
    (asserts! (not (var-get system-paused)) err-not-authorized)
    (asserts! (is-school-active school) err-school-inactive)
    (asserts! (is-none (map-get? students { school: school, student-id: student-id })) err-payment-exists)
    (map-set students
      { school: school, student-id: student-id }
      {
        name: student-name,
        parent: parent,
        total-paid: u0,
        total-due: total-due,
        enrolled-block: burn-block-height,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (update-student-status (student-id (string-ascii 50)) (active bool))
  (let
    (
      (school tx-sender)
    )
    (asserts! (is-school-active school) err-school-inactive)
    (match (map-get? students { school: school, student-id: student-id })
      student-data
      (begin
        (map-set students
          { school: school, student-id: student-id }
          (merge student-data { active: active })
        )
        (ok true)
      )
      err-invalid-student
    )
  )
)

;; Payment functions

(define-public (submit-payment (school principal) (student-id (string-ascii 50)) (amount uint) (category-id uint) (term (string-ascii 20)) (notes (string-ascii 200)))
  (let
    (
      (payment-id (+ (var-get total-payments) u1))
      (parent tx-sender)
    )
    (asserts! (not (var-get system-paused)) err-not-authorized)
    (asserts! (is-school-active school) err-school-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-some (map-get? students { school: school, student-id: student-id })) err-invalid-student)
    (asserts! (is-some (map-get? fee-categories { school: school, category-id: category-id })) err-invalid-category)
    
    ;; Transfer payment to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record payment
    (map-set payments payment-id {
      school: school,
      student-id: student-id,
      parent: parent,
      amount: amount,
      category-id: category-id,
      payment-block: burn-block-height,
      academic-term: term,
      status: "completed",
      notes: notes
    })
    
    ;; Update school totals
    (match (map-get? schools school)
      school-data
      (map-set schools school (merge school-data { total-collected: (+ (get total-collected school-data) amount) }))
      false
    )
    
    ;; Update student payment totals
    (match (map-get? students { school: school, student-id: student-id })
      student-data
      (map-set students { school: school, student-id: student-id } (merge student-data { total-paid: (+ (get total-paid student-data) amount) }))
      false
    )
    
    ;; Update term payment tracking
    (match (map-get? student-payments { school: school, student-id: student-id, term: term })
      term-data
      (map-set student-payments
        { school: school, student-id: student-id, term: term }
        {
          total-paid: (+ (get total-paid term-data) amount),
          payment-count: (+ (get payment-count term-data) u1),
          last-payment-block: burn-block-height
        }
      )
      (map-set student-payments
        { school: school, student-id: student-id, term: term }
        {
          total-paid: amount,
          payment-count: u1,
          last-payment-block: burn-block-height
        }
      )
    )
    
    ;; Update category balance
    (map-set category-balances
      { school: school, category-id: category-id }
      (+ (get-category-balance school category-id) amount)
    )
    
    (var-set total-payments payment-id)
    (ok payment-id)
  )
)

;; Withdrawal functions

(define-public (withdraw-funds (amount uint) (category-id uint) (purpose (string-ascii 200)) (recipient principal))
  (let
    (
      (school tx-sender)
      (current-withdrawals (get-withdrawal-count school))
      (new-withdrawal-id (+ current-withdrawals u1))
      (category-balance (get-category-balance school category-id))
    )
    (asserts! (not (var-get system-paused)) err-not-authorized)
    (asserts! (is-school-active school) err-school-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-some (map-get? fee-categories { school: school, category-id: category-id })) err-invalid-category)
    (asserts! (>= category-balance amount) err-insufficient-balance)
    
    ;; Check school has sufficient balance
    (unwrap! (match (get-school-available-balance school)
      ok-balance (ok ok-balance)
      error-val (err error-val)
    ) err-school-not-found)
    
    (asserts! (>= (unwrap-panic (get-school-available-balance school)) amount) err-insufficient-balance)
    
    ;; Transfer funds from contract
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    
    ;; Record withdrawal
    (map-set withdrawals
      { school: school, withdrawal-id: new-withdrawal-id }
      {
        amount: amount,
        category-id: category-id,
        purpose: purpose,
        withdrawn-block: burn-block-height,
        recipient: recipient
      }
    )
    
    ;; Update school withdrawal total
    (match (map-get? schools school)
      school-data
      (map-set schools school (merge school-data { total-withdrawn: (+ (get total-withdrawn school-data) amount) }))
      false
    )
    
    ;; Update category balance
    (map-set category-balances
      { school: school, category-id: category-id }
      (- category-balance amount)
    )
    
    (map-set school-withdrawal-count school new-withdrawal-id)
    (ok new-withdrawal-id)
  )
)

;; title: school-fee-manager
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

