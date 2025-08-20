(define-constant ERR_SPOT_NOT_FOUND (err u100))
(define-constant ERR_SPOT_NOT_AVAILABLE (err u101))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u102))
(define-constant ERR_NOT_OWNER (err u103))
(define-constant ERR_BOOKING_NOT_FOUND (err u104))
(define-constant ERR_BOOKING_ACTIVE (err u105))
(define-constant ERR_UNAUTHORIZED (err u106))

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
