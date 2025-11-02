;; Energy Storage Marketplace Contract
;; A decentralized platform for trading battery storage capacity in microgrid networks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-capacity (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-booking-expired (err u106))
(define-constant err-booking-active (err u107))
(define-constant err-insufficient-funds (err u108))
(define-constant err-invalid-time (err u109))
(define-constant err-capacity-exceeded (err u110))
(define-constant err-booking-not-active (err u111))
(define-constant err-invalid-booking (err u112))

;; Data Variables
(define-data-var battery-system-nonce uint u0)
(define-data-var booking-nonce uint u0)
(define-data-var platform-fee-percent uint u5) ;; 5% platform fee
(define-data-var total-capacity-shared uint u0)
(define-data-var total-energy-transferred uint u0)

;; Data Maps

;; Battery System Registry
(define-map battery-systems
  { system-id: uint }
  {
    owner: principal,
    total-capacity: uint,  ;; in kWh * 1000 (for precision)
    available-capacity: uint,
    reserved-capacity: uint,
    hourly-rate: uint,  ;; STX per kWh-hour * 1000
    min-booking-duration: uint,  ;; in hours
    is-active: bool,
    created-at: uint,
    total-earnings: uint,
    successful-bookings: uint,
    rating-sum: uint,
    rating-count: uint
  }
)

;; Owner to System ID mapping
(define-map owner-systems
  { owner: principal }
  { system-id: uint }
)

;; Booking Registry
(define-map bookings
  { booking-id: uint }
  {
    system-id: uint,
    renter: principal,
    capacity-reserved: uint,  ;; kWh * 1000
    start-time: uint,
    end-time: uint,
    hourly-rate: uint,
    total-cost: uint,
    deposit-paid: uint,
    energy-deposited: uint,
    energy-withdrawn: uint,
    status: (string-ascii 20),  ;; active, completed, cancelled
    created-at: uint,
    settled-at: uint
  }
)

;; Active bookings per system
(define-map system-active-bookings
  { system-id: uint, booking-id: uint }
  { reserved: bool }
)

;; User booking history
(define-map user-bookings
  { user: principal, index: uint }
  { booking-id: uint }
)

(define-map user-booking-count
  { user: principal }
  { count: uint }
)

;; Provider earnings tracking
(define-map provider-balances
  { provider: principal }
  { balance: uint, withdrawn: uint }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    total-bookings: uint,
    completed-bookings: uint,
    total-spent: uint,
    total-energy-stored: uint,
    reputation-score: uint
  }
)

;; Energy transfer ledger
(define-map energy-transfers
  { booking-id: uint, transfer-index: uint }
  {
    transfer-type: (string-ascii 10),  ;; deposit or withdraw
    amount: uint,
    timestamp: uint,
    recorded-by: principal
  }
)

(define-map booking-transfer-count
  { booking-id: uint }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-battery-system (system-id uint))
  (map-get? battery-systems { system-id: system-id })
)

(define-read-only (get-owner-system (owner principal))
  (map-get? owner-systems { owner: owner })
)

(define-read-only (get-booking (booking-id uint))
  (map-get? bookings { booking-id: booking-id })
)

(define-read-only (get-provider-balance (provider principal))
  (default-to 
    { balance: u0, withdrawn: u0 }
    (map-get? provider-balances { provider: provider })
  )
)

(define-read-only (get-user-stats (user principal))
  (default-to
    { total-bookings: u0, completed-bookings: u0, total-spent: u0, total-energy-stored: u0, reputation-score: u100 }
    (map-get? user-stats { user: user })
  )
)

(define-read-only (get-platform-stats)
  {
    total-systems: (var-get battery-system-nonce),
    total-bookings: (var-get booking-nonce),
    total-capacity-shared: (var-get total-capacity-shared),
    total-energy-transferred: (var-get total-energy-transferred),
    platform-fee: (var-get platform-fee-percent)
  }
)

(define-read-only (calculate-booking-cost (capacity uint) (duration-hours uint) (hourly-rate uint))
  (ok (* (* capacity duration-hours) hourly-rate))
)

(define-read-only (get-available-systems (min-capacity uint))
  (ok (var-get battery-system-nonce))
)

;; Public functions

;; Register a new battery system
(define-public (register-battery-system 
    (total-capacity uint)
    (available-capacity uint)
    (hourly-rate uint)
    (min-booking-duration uint)
  )
  (let
    (
      (system-id (+ (var-get battery-system-nonce) u1))
      (existing-system (map-get? owner-systems { owner: tx-sender }))
    )
    (asserts! (is-none existing-system) err-already-exists)
    (asserts! (> total-capacity u0) err-invalid-amount)
    (asserts! (<= available-capacity total-capacity) err-invalid-amount)
    (asserts! (> hourly-rate u0) err-invalid-amount)
    
    (map-set battery-systems
      { system-id: system-id }
      {
        owner: tx-sender,
        total-capacity: total-capacity,
        available-capacity: available-capacity,
        reserved-capacity: u0,
        hourly-rate: hourly-rate,
        min-booking-duration: min-booking-duration,
        is-active: true,
        created-at: burn-block-height,
        total-earnings: u0,
        successful-bookings: u0,
        rating-sum: u0,
        rating-count: u0
      }
    )
    
    (map-set owner-systems
      { owner: tx-sender }
      { system-id: system-id }
    )
    
    (var-set battery-system-nonce system-id)
    (var-set total-capacity-shared (+ (var-get total-capacity-shared) available-capacity))
    
    (ok system-id)
  )
)

;; Update battery pricing
(define-public (update-pricing (system-id uint) (new-hourly-rate uint))
  (let
    (
      (system (unwrap! (map-get? battery-systems { system-id: system-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner system)) err-unauthorized)
    (asserts! (> new-hourly-rate u0) err-invalid-amount)
    
    (map-set battery-systems
      { system-id: system-id }
      (merge system { hourly-rate: new-hourly-rate })
    )
    
    (ok true)
  )
)

;; Update available capacity
(define-public (update-availability (system-id uint) (new-available-capacity uint))
  (let
    (
      (system (unwrap! (map-get? battery-systems { system-id: system-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner system)) err-unauthorized)
    (asserts! (<= new-available-capacity (get total-capacity system)) err-capacity-exceeded)
    (asserts! (>= new-available-capacity (get reserved-capacity system)) err-insufficient-capacity)
    
    (map-set battery-systems
      { system-id: system-id }
      (merge system { available-capacity: new-available-capacity })
    )
    
    (ok true)
  )
)

;; Book battery capacity
(define-public (book-capacity 
    (system-id uint)
    (capacity-requested uint)
    (duration-hours uint)
  )
  (let
    (
      (system (unwrap! (map-get? battery-systems { system-id: system-id }) err-not-found))
      (booking-id (+ (var-get booking-nonce) u1))
      (available (- (get available-capacity system) (get reserved-capacity system)))
      (total-cost (/ (* (* capacity-requested duration-hours) (get hourly-rate system)) u1000))
      (deposit-required total-cost)
      (user-count (default-to u0 (get count (map-get? user-booking-count { user: tx-sender }))))
    )
    (asserts! (get is-active system) err-not-found)
    (asserts! (>= available capacity-requested) err-insufficient-capacity)
    (asserts! (>= duration-hours (get min-booking-duration system)) err-invalid-time)
    (asserts! (> capacity-requested u0) err-invalid-amount)
    
    ;; Create booking
    (try! (stx-transfer? deposit-required tx-sender (as-contract tx-sender)))
    
    (map-set bookings
      { booking-id: booking-id }
      {
        system-id: system-id,
        renter: tx-sender,
        capacity-reserved: capacity-requested,
        start-time: burn-block-height,
        end-time: (+ burn-block-height (* duration-hours u6)),  ;; assuming ~10 min blocks
        hourly-rate: (get hourly-rate system),
        total-cost: total-cost,
        deposit-paid: deposit-required,
        energy-deposited: u0,
        energy-withdrawn: u0,
        status: "active",
        created-at: burn-block-height,
        settled-at: u0
      }
    )
    
    (map-set system-active-bookings
      { system-id: system-id, booking-id: booking-id }
      { reserved: true }
    )
    
    (map-set user-bookings
      { user: tx-sender, index: user-count }
      { booking-id: booking-id }
    )
    
    (map-set user-booking-count
      { user: tx-sender }
      { count: (+ user-count u1) }
    )
    
    ;; Update system reserved capacity
    (map-set battery-systems
      { system-id: system-id }
      (merge system { 
        reserved-capacity: (+ (get reserved-capacity system) capacity-requested)
      })
    )
    
    ;; Update user stats
    (let
      (
        (stats (get-user-stats tx-sender))
      )
      (map-set user-stats
        { user: tx-sender }
        (merge stats { total-bookings: (+ (get total-bookings stats) u1) })
      )
    )
    
    (var-set booking-nonce booking-id)
    
    (ok booking-id)
  )
)

;; Record energy deposit
(define-public (record-deposit (booking-id uint) (amount uint))
  (let
    (
      (booking (unwrap! (map-get? bookings { booking-id: booking-id }) err-not-found))
      (system (unwrap! (map-get? battery-systems { system-id: (get system-id booking) }) err-not-found))
      (transfer-count (default-to u0 (get count (map-get? booking-transfer-count { booking-id: booking-id }))))
    )
    (asserts! (is-eq tx-sender (get renter booking)) err-unauthorized)
    (asserts! (is-eq (get status booking) "active") err-booking-not-active)
    (asserts! (<= burn-block-height (get end-time booking)) err-booking-expired)
    (asserts! (<= (+ (get energy-deposited booking) amount) (* (get capacity-reserved booking) u1000)) err-capacity-exceeded)
    
    (map-set bookings
      { booking-id: booking-id }
      (merge booking { energy-deposited: (+ (get energy-deposited booking) amount) })
    )
    
    (map-set energy-transfers
      { booking-id: booking-id, transfer-index: transfer-count }
      {
        transfer-type: "deposit",
        amount: amount,
        timestamp: burn-block-height,
        recorded-by: tx-sender
      }
    )
    
    (map-set booking-transfer-count
      { booking-id: booking-id }
      { count: (+ transfer-count u1) }
    )
    
    (var-set total-energy-transferred (+ (var-get total-energy-transferred) amount))
    
    (ok true)
  )
)

;; Record energy withdrawal
(define-public (record-withdrawal (booking-id uint) (amount uint))
  (let
    (
      (booking (unwrap! (map-get? bookings { booking-id: booking-id }) err-not-found))
      (system (unwrap! (map-get? battery-systems { system-id: (get system-id booking) }) err-not-found))
      (transfer-count (default-to u0 (get count (map-get? booking-transfer-count { booking-id: booking-id }))))
    )
    (asserts! (is-eq tx-sender (get renter booking)) err-unauthorized)
    (asserts! (is-eq (get status booking) "active") err-booking-not-active)
    (asserts! (<= (+ (get energy-withdrawn booking) amount) (get energy-deposited booking)) err-invalid-amount)
    
    (map-set bookings
      { booking-id: booking-id }
      (merge booking { energy-withdrawn: (+ (get energy-withdrawn booking) amount) })
    )
    
    (map-set energy-transfers
      { booking-id: booking-id, transfer-index: transfer-count }
      {
        transfer-type: "withdraw",
        amount: amount,
        timestamp: burn-block-height,
        recorded-by: tx-sender
      }
    )
    
    (map-set booking-transfer-count
      { booking-id: booking-id }
      { count: (+ transfer-count u1) }
    )
    
    (ok true)
  )
)

;; Complete booking and settle payment
(define-public (release-booking (booking-id uint))
  (let
    (
      (booking (unwrap! (map-get? bookings { booking-id: booking-id }) err-not-found))
      (system (unwrap! (map-get? battery-systems { system-id: (get system-id booking) }) err-not-found))
      (provider-owner (get owner system))
      (platform-fee (/ (* (get total-cost booking) (var-get platform-fee-percent)) u100))
      (provider-payment (- (get total-cost booking) platform-fee))
      (provider-bal (get-provider-balance provider-owner))
      (user-current-stats (get-user-stats (get renter booking)))
    )
    (asserts! (is-eq tx-sender (get renter booking)) err-unauthorized)
    (asserts! (is-eq (get status booking) "active") err-booking-not-active)
    
    ;; Transfer payment from contract to provider balance
    (map-set provider-balances
      { provider: provider-owner }
      { 
        balance: (+ (get balance provider-bal) provider-payment),
        withdrawn: (get withdrawn provider-bal)
      }
    )
    
    ;; Update booking status
    (map-set bookings
      { booking-id: booking-id }
      (merge booking { 
        status: "completed",
        settled-at: burn-block-height
      })
    )
    
    ;; Update system
    (map-set battery-systems
      { system-id: (get system-id booking) }
      (merge system { 
        reserved-capacity: (- (get reserved-capacity system) (get capacity-reserved booking)),
        total-earnings: (+ (get total-earnings system) provider-payment),
        successful-bookings: (+ (get successful-bookings system) u1)
      })
    )
    
    ;; Update user stats
    (map-set user-stats
      { user: (get renter booking) }
      (merge user-current-stats {
        completed-bookings: (+ (get completed-bookings user-current-stats) u1),
        total-spent: (+ (get total-spent user-current-stats) (get total-cost booking)),
        total-energy-stored: (+ (get total-energy-stored user-current-stats) (get energy-deposited booking))
      })
    )
    
    (ok true)
  )
)

;; Provider withdraws earnings
(define-public (withdraw-earnings (amount uint))
  (let
    (
      (provider-bal (get-provider-balance tx-sender))
    )
    (asserts! (>= (get balance provider-bal) amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (map-set provider-balances
      { provider: tx-sender }
      {
        balance: (- (get balance provider-bal) amount),
        withdrawn: (+ (get withdrawn provider-bal) amount)
      }
    )
    
    (ok true)
  )
)

;; Admin functions

(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-amount)  ;; Max 20% fee
    (var-set platform-fee-percent new-fee)
    (ok true)
  )
)

(define-public (toggle-system-status (system-id uint))
  (let
    (
      (system (unwrap! (map-get? battery-systems { system-id: system-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner system)) err-unauthorized)
    
    (map-set battery-systems
      { system-id: system-id }
      (merge system { is-active: (not (get is-active system)) })
    )
    
    (ok true)
  )
)

;; title: energy-storage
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

