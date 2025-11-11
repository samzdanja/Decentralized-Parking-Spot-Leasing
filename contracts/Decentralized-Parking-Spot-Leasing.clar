(define-constant ERR_SPOT_NOT_FOUND (err u100))
(define-constant ERR_SPOT_NOT_AVAILABLE (err u101))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u102))
(define-constant ERR_NOT_OWNER (err u103))
(define-constant ERR_BOOKING_NOT_FOUND (err u104))
(define-constant ERR_BOOKING_ACTIVE (err u105))
(define-constant ERR_UNAUTHORIZED (err u106))

(define-constant ERR_INVALID_RATING (err u200))
(define-constant ERR_ALREADY_RATED (err u201))
(define-constant ERR_CANNOT_RATE_OWN_SPOT (err u202))
(define-constant ERR_BOOKING_NOT_COMPLETED (err u203))

(define-constant ERR_INVALID_MULTIPLIER (err u300))
(define-constant ERR_PRICING_NOT_ENABLED (err u301))

(define-constant ERR_DISPUTE_NOT_FOUND (err u400))
(define-constant ERR_DISPUTE_ALREADY_EXISTS (err u401))
(define-constant ERR_DISPUTE_ALREADY_RESOLVED (err u402))
(define-constant ERR_INVALID_DISPUTE_REASON (err u403))
(define-constant ERR_DISPUTE_WINDOW_CLOSED (err u404))

(define-constant DISPUTE_WINDOW_BLOCKS u144)

(define-data-var next-spot-id uint u1)
(define-data-var next-booking-id uint u1)

(define-map parking-spots uint {
    owner: principal,
    hourly-rate: uint,
    is-available: bool,
    location: (string-ascii 100)
})

(define-map bookings uint {
    spot-id: uint,
    renter: principal,
    start-block: uint,
    duration-blocks: uint,
    total-paid: uint
})

(define-map owner-earnings principal uint)

(define-public (register-spot (hourly-rate uint) (location (string-ascii 100)))
    (let (
        (spot-id (var-get next-spot-id))
    )
        (map-set parking-spots spot-id {
            owner: tx-sender,
            hourly-rate: hourly-rate,
            is-available: true,
            location: location
        })
        (var-set next-spot-id (+ spot-id u1))
        (ok spot-id)
    )
)

(define-public (book-spot (spot-id uint) (duration-blocks uint))
    (let (
        (spot (unwrap! (map-get? parking-spots spot-id) ERR_SPOT_NOT_FOUND))
        (booking-id (var-get next-booking-id))
        (total-cost (* (get hourly-rate spot) duration-blocks))
        (current-block stacks-block-height)
    )
        (asserts! (get is-available spot) ERR_SPOT_NOT_AVAILABLE)
        (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
        
        (map-set bookings booking-id {
            spot-id: spot-id,
            renter: tx-sender,
            start-block: current-block,
            duration-blocks: duration-blocks,
            total-paid: total-cost
        })
        
        (map-set parking-spots spot-id 
            (merge spot { is-available: false })
        )
        
        (let (
            (owner (get owner spot))
            (current-earnings (default-to u0 (map-get? owner-earnings owner)))
        )
            (map-set owner-earnings owner (+ current-earnings total-cost))
        )
        
        (var-set next-booking-id (+ booking-id u1))
        (ok booking-id)
    )
)

(define-public (end-booking (booking-id uint))
    (let (
        (booking (unwrap! (map-get? bookings booking-id) ERR_BOOKING_NOT_FOUND))
        (spot-id (get spot-id booking))
        (spot (unwrap! (map-get? parking-spots spot-id) ERR_SPOT_NOT_FOUND))
        (current-block stacks-block-height)
        (booking-end-block (+ (get start-block booking) (get duration-blocks booking)))
    )
        (asserts! (or (is-eq tx-sender (get renter booking)) 
                     (is-eq tx-sender (get owner spot))
                     (>= current-block booking-end-block)) ERR_UNAUTHORIZED)
        
        (map-delete bookings booking-id)
        (map-set parking-spots spot-id 
            (merge spot { is-available: true })
        )
        (ok true)
    )
)

(define-public (withdraw-earnings)
    (let (
        (earnings (default-to u0 (map-get? owner-earnings tx-sender)))
    )
        (asserts! (> earnings u0) (err u107))
        (try! (as-contract (stx-transfer? earnings tx-sender tx-sender)))
        (map-delete owner-earnings tx-sender)
        (ok earnings)
    )
)

(define-public (update-spot-rate (spot-id uint) (new-rate uint))
    (let (
        (spot (unwrap! (map-get? parking-spots spot-id) ERR_SPOT_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get owner spot)) ERR_NOT_OWNER)
        (asserts! (get is-available spot) ERR_BOOKING_ACTIVE)
        (map-set parking-spots spot-id 
            (merge spot { hourly-rate: new-rate })
        )
        (ok true)
    )
)

(define-read-only (get-spot-info (spot-id uint))
    (map-get? parking-spots spot-id)
)

(define-read-only (get-booking-info (booking-id uint))
    (map-get? bookings booking-id)
)

(define-read-only (get-owner-earnings (owner principal))
    (default-to u0 (map-get? owner-earnings owner))
)

(define-read-only (is-booking-expired (booking-id uint))
    (match (map-get? bookings booking-id)
        booking (>= stacks-block-height (+ (get start-block booking) (get duration-blocks booking)))
        false
    )
)

(define-read-only (get-available-spots)
    (let (
        (spot-count (- (var-get next-spot-id) u1))
        (result (list))
    )
        (fold check-spot-availability 
              (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20) 
              result)
    )
)

(define-private (check-spot-availability (spot-id uint) (acc (list 20 uint)))
    (match (map-get? parking-spots spot-id)
        spot (if (get is-available spot) 
                 (unwrap-panic (as-max-len? (append acc spot-id) u20))
                 acc)
        acc
    )
)

(define-read-only (calculate-cost (spot-id uint) (duration-blocks uint))
    (match (map-get? parking-spots spot-id)
        spot (ok (* (get hourly-rate spot) duration-blocks))
        ERR_SPOT_NOT_FOUND
    )
)

(define-public (force-end-expired-booking (booking-id uint))
    (let (
        (booking (unwrap! (map-get? bookings booking-id) ERR_BOOKING_NOT_FOUND))
        (current-block stacks-block-height)
        (booking-end-block (+ (get start-block booking) (get duration-blocks booking)))
    )
        (asserts! (>= current-block booking-end-block) (err u108))
        (try! (end-booking booking-id))
        (ok true)
    )
)



(define-map spot-ratings uint {
    total-rating: uint,
    rating-count: uint,
    average-rating: uint
})

(define-map user-spot-ratings { renter: principal, spot-id: uint } bool)

(define-public (rate-spot (booking-id uint) (rating uint))
    (let (
        (booking (unwrap! (map-get? bookings booking-id) ERR_BOOKING_NOT_FOUND))
        (spot-id (get spot-id booking))
        (spot (unwrap! (map-get? parking-spots spot-id) ERR_SPOT_NOT_FOUND))
        (current-block stacks-block-height)
        (booking-end-block (+ (get start-block booking) (get duration-blocks booking)))
        (rating-key { renter: tx-sender, spot-id: spot-id })
        (current-ratings (default-to { total-rating: u0, rating-count: u0, average-rating: u0 } 
                                     (map-get? spot-ratings spot-id)))
    )
        (asserts! (is-eq tx-sender (get renter booking)) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq tx-sender (get owner spot))) ERR_CANNOT_RATE_OWN_SPOT)
        (asserts! (>= current-block booking-end-block) ERR_BOOKING_NOT_COMPLETED)
        (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
        (asserts! (is-none (map-get? user-spot-ratings rating-key)) ERR_ALREADY_RATED)
        
        (let (
            (new-total (+ (get total-rating current-ratings) rating))
            (new-count (+ (get rating-count current-ratings) u1))
            (new-average (/ new-total new-count))
        )
            (map-set spot-ratings spot-id {
                total-rating: new-total,
                rating-count: new-count,
                average-rating: new-average
            })
            (map-set user-spot-ratings rating-key true)
        )
        (ok true)
    )
)

(define-read-only (get-spot-rating (spot-id uint))
    (map-get? spot-ratings spot-id)
)

(define-read-only (get-spot-average-rating (spot-id uint))
    (match (map-get? spot-ratings spot-id)
        ratings (some (get average-rating ratings))
        none
    )
)

(define-read-only (has-user-rated-spot (renter principal) (spot-id uint))
    (is-some (map-get? user-spot-ratings { renter: renter, spot-id: spot-id }))
)

(define-read-only (get-top-rated-spots)
    (let (
        (spot-count (- (var-get next-spot-id) u1))
        (result (list))
    )
        (fold check-spot-rating
              (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20)
              result)
    )
)

(define-private (check-spot-rating (spot-id uint) (acc (list 20 { spot-id: uint, rating: uint })))
    (match (map-get? spot-ratings spot-id)
        ratings (if (>= (get average-rating ratings) u4)
                    (unwrap-panic (as-max-len? (append acc { spot-id: spot-id, rating: (get average-rating ratings) }) u20))
                    acc)
        acc
    )
)


(define-map spot-demand-metrics uint {
    total-attempts: uint,
    successful-bookings: uint,
    last-booking-block: uint,
    base-rate: uint
})

(define-map spot-pricing-settings uint {
    dynamic-enabled: bool,
    min-rate: uint,
    max-rate: uint,
    surge-multiplier: uint
})

(define-public (enable-dynamic-pricing (spot-id uint) (min-rate uint) (max-rate uint))
    (let (
        (spot (unwrap! (map-get? parking-spots spot-id) ERR_SPOT_NOT_FOUND))
        (current-rate (get hourly-rate spot))
    )
        (asserts! (is-eq tx-sender (get owner spot)) ERR_NOT_OWNER)
        (asserts! (< min-rate max-rate) ERR_INVALID_MULTIPLIER)
        (map-set spot-pricing-settings spot-id {
            dynamic-enabled: true,
            min-rate: min-rate,
            max-rate: max-rate,
            surge-multiplier: u150
        })
        (map-set spot-demand-metrics spot-id {
            total-attempts: u0,
            successful-bookings: u0,
            last-booking-block: stacks-block-height,
            base-rate: current-rate
        })
        (ok true)
    )
)

(define-public (record-booking-demand (spot-id uint) (successful bool))
    (let (
        (metrics (default-to { total-attempts: u0, successful-bookings: u0, last-booking-block: u0, base-rate: u1000 } 
                             (map-get? spot-demand-metrics spot-id)))
        (new-attempts (+ (get total-attempts metrics) u1))
        (new-successes (if successful (+ (get successful-bookings metrics) u1) (get successful-bookings metrics)))
    )
        (map-set spot-demand-metrics spot-id {
            total-attempts: new-attempts,
            successful-bookings: new-successes,
            last-booking-block: stacks-block-height,
            base-rate: (get base-rate metrics)
        })
        (ok true)
    )
)

(define-public (adjust-spot-price (spot-id uint))
    (let (
        (spot (unwrap! (map-get? parking-spots spot-id) ERR_SPOT_NOT_FOUND))
        (settings (unwrap! (map-get? spot-pricing-settings spot-id) ERR_PRICING_NOT_ENABLED))
        (metrics (unwrap! (map-get? spot-demand-metrics spot-id) ERR_PRICING_NOT_ENABLED))
        (suggested-rate (unwrap! (calculate-suggested-rate spot-id) ERR_PRICING_NOT_ENABLED))
    )
        (asserts! (is-eq tx-sender (get owner spot)) ERR_NOT_OWNER)
        (asserts! (get dynamic-enabled settings) ERR_PRICING_NOT_ENABLED)
        (map-set parking-spots spot-id (merge spot { hourly-rate: suggested-rate }))
        (ok suggested-rate)
    )
)

(define-read-only (calculate-suggested-rate (spot-id uint))
    (match (map-get? spot-demand-metrics spot-id)
        metrics (match (map-get? spot-pricing-settings spot-id)
            settings (let (
                (base (get base-rate metrics))
                (demand-ratio (if (> (get total-attempts metrics) u0)
                                 (/ (* (get successful-bookings metrics) u100) (get total-attempts metrics))
                                 u50))
                (adjusted-rate (if (>= demand-ratio u80)
                                  (/ (* base (get surge-multiplier settings)) u100)
                                  base))
                (clamped-rate (if (> adjusted-rate (get max-rate settings))
                                 (get max-rate settings)
                                 (if (< adjusted-rate (get min-rate settings))
                                     (get min-rate settings)
                                     adjusted-rate)))
            )
                (ok clamped-rate))
            (err u0))
        (err u0)
    )
)

(define-read-only (get-demand-metrics (spot-id uint))
    (map-get? spot-demand-metrics spot-id)
)

(define-read-only (get-pricing-settings (spot-id uint))
    (map-get? spot-pricing-settings spot-id)
)


(define-map booking-disputes uint {
    booking-id: uint,
    disputer: principal,
    reason: (string-ascii 200),
    filed-at-block: uint,
    is-resolved: bool,
    refund-percentage: uint,
    resolver: (optional principal)
})

(define-map dispute-evidence { dispute-id: uint, party: principal } (string-ascii 300))

(define-data-var next-dispute-id uint u1)

(define-public (file-dispute (booking-id uint) (reason (string-ascii 200)))
    (let (
        (booking (unwrap! (map-get? bookings booking-id) ERR_BOOKING_NOT_FOUND))
        (spot-id (get spot-id booking))
        (booking-end (+ (get start-block booking) (get duration-blocks booking)))
        (dispute-id (var-get next-dispute-id))
        (current-block stacks-block-height)
    )
        (asserts! (is-eq tx-sender (get renter booking)) ERR_UNAUTHORIZED)
        (asserts! (<= current-block (+ booking-end DISPUTE_WINDOW_BLOCKS)) ERR_DISPUTE_WINDOW_CLOSED)
        (asserts! (>= (len reason) u10) ERR_INVALID_DISPUTE_REASON)
        
        (map-set booking-disputes dispute-id {
            booking-id: booking-id,
            disputer: tx-sender,
            reason: reason,
            filed-at-block: current-block,
            is-resolved: false,
            refund-percentage: u0,
            resolver: none
        })
        (var-set next-dispute-id (+ dispute-id u1))
        (ok dispute-id)
    )
)

(define-public (resolve-dispute (dispute-id uint) (refund-percentage uint))
    (let (
        (dispute (unwrap! (map-get? booking-disputes dispute-id) ERR_DISPUTE_NOT_FOUND))
        (booking (unwrap! (map-get? bookings (get booking-id dispute)) ERR_BOOKING_NOT_FOUND))
        (spot (unwrap! (map-get? parking-spots (get spot-id booking)) ERR_SPOT_NOT_FOUND))
        (refund-amount (/ (* (get total-paid booking) refund-percentage) u100))
    )
        (asserts! (not (get is-resolved dispute)) ERR_DISPUTE_ALREADY_RESOLVED)
        (asserts! (<= refund-percentage u100) ERR_INVALID_MULTIPLIER)
        
        (if (> refund-amount u0)
            (try! (as-contract (stx-transfer? refund-amount tx-sender (get disputer dispute))))
            true
        )
        
        (map-set booking-disputes dispute-id (merge dispute { 
            is-resolved: true, 
            refund-percentage: refund-percentage,
            resolver: (some tx-sender)
        }))
        (ok refund-amount)
    )
)

(define-read-only (get-dispute-info (dispute-id uint))
    (map-get? booking-disputes dispute-id)
)

(define-read-only (can-file-dispute (booking-id uint))
    (match (map-get? bookings booking-id)
        booking (let (
            (booking-end (+ (get start-block booking) (get duration-blocks booking)))
        )
            (<= stacks-block-height (+ booking-end DISPUTE_WINDOW_BLOCKS)))
        false
    )
)