;; title: shoe-proximity-sensor-fusion
;; version: 1.0.0
;; summary: Infers workout intent from distance between user and sneakers
;; description: Tracks shoe proximity events and generates accountability scores

;;Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-distance (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Distance thresholds (in arbitrary units)
(define-constant threshold-touching u10)
(define-constant threshold-nearby u50)
(define-constant threshold-room u100)
(define-constant threshold-house u500)
(define-constant threshold-abandoned u1000)

;; Scoring weights
(define-constant weight-touching u100)
(define-constant weight-nearby u75)
(define-constant weight-room u50)
(define-constant weight-house u25)
(define-constant weight-abandoned u0)

;; Data Variables
(define-data-var total-events uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map user-profiles
  principal
  {
    total-checks: uint,
    intent-score: uint,
    last-distance: uint,
    last-check-height: uint,
    registered-at: uint
  }
)

(define-map proximity-events
  uint
  {
    user: principal,
    distance: uint,
    timestamp: uint,
    block-height: uint,
    intent-level: (string-ascii 20)
  }
)

(define-map shoe-registry
  { user: principal, shoe-id: uint }
  {
    shoe-name: (string-ascii 50),
    registered-at: uint,
    last-seen-distance: uint
  }
)

(define-map user-statistics
  principal
  {
    avg-distance: uint,
    best-streak: uint,
    current-streak: uint,
    total-workouts: uint
  }
)

;; Private Functions
(define-private (calculate-intent-score (distance uint))
  (if (<= distance threshold-touching)
    weight-touching
    (if (<= distance threshold-nearby)
      weight-nearby
      (if (<= distance threshold-room)
        weight-room
        (if (<= distance threshold-house)
          weight-house
          weight-abandoned
        )
      )
    )
  )
)

(define-private (get-intent-level (distance uint))
  (if (<= distance threshold-touching)
    "committed"
    (if (<= distance threshold-nearby)
      "motivated"
      (if (<= distance threshold-room)
        "considering"
        (if (<= distance threshold-house)
          "avoiding"
          "abandoned"
        )
      )
    )
  )
)

(define-private (update-user-statistics (user principal) (distance uint))
  (let
    (
      (stats (default-to
        { avg-distance: u0, best-streak: u0, current-streak: u0, total-workouts: u0 }
        (map-get? user-statistics user)
      ))
      (profile (unwrap! (map-get? user-profiles user) false))
      (new-avg (/ (+ (* (get avg-distance stats) (get total-checks profile)) distance)
                   (+ (get total-checks profile) u1)))
      (new-streak (if (<= distance threshold-nearby)
                    (+ (get current-streak stats) u1)
                    u0))
      (new-best (if (> new-streak (get best-streak stats))
                  new-streak
                  (get best-streak stats)))
      (new-workouts (if (<= distance threshold-touching)
                      (+ (get total-workouts stats) u1)
                      (get total-workouts stats)))
    )
    (map-set user-statistics user {
      avg-distance: new-avg,
      best-streak: new-best,
      current-streak: new-streak,
      total-workouts: new-workouts
    })
    true
  )
)

;; Public Functions
(define-public (register-user)
  (let
    (
      (existing (map-get? user-profiles tx-sender))
    )
    (asserts! (is-none existing) err-already-exists)
    (asserts! (not (var-get contract-paused)) (err u105))
    (ok (map-set user-profiles tx-sender {
      total-checks: u0,
      intent-score: u0,
      last-distance: u0,
      last-check-height: block-height,
      registered-at: block-height
    }))
  )
)

(define-public (record-proximity (distance uint) (user principal))
  (let
    (
      (event-id (var-get total-events))
      (profile (unwrap! (map-get? user-profiles user) err-not-found))
      (intent-score (calculate-intent-score distance))
      (intent-level (get-intent-level distance))
      (new-total-score (+ (get intent-score profile) intent-score))
      (new-checks (+ (get total-checks profile) u1))
    )
    (asserts! (is-eq tx-sender user) err-unauthorized)
    (asserts! (not (var-get contract-paused)) (err u105))
    (asserts! (<= distance threshold-abandoned) err-invalid-distance)
    
    ;; Record event
    (map-set proximity-events event-id {
      user: user,
      distance: distance,
      timestamp: block-height,
      block-height: block-height,
      intent-level: intent-level
    })
    
    ;; Update profile
    (map-set user-profiles user {
      total-checks: new-checks,
      intent-score: new-total-score,
      last-distance: distance,
      last-check-height: block-height,
      registered-at: (get registered-at profile)
    })
    
    ;; Update statistics
    (update-user-statistics user distance)
    
    ;; Increment total events
    (var-set total-events (+ event-id u1))
    
    (ok event-id)
  )
)

(define-public (register-shoe (shoe-id uint) (shoe-name (string-ascii 50)))
  (let
    (
      (profile (unwrap! (map-get? user-profiles tx-sender) err-not-found))
    )
    (ok (map-set shoe-registry { user: tx-sender, shoe-id: shoe-id } {
      shoe-name: shoe-name,
      registered-at: block-height,
      last-seen-distance: u0
    }))
  )
)

(define-public (update-shoe-distance (shoe-id uint) (distance uint))
  (let
    (
      (shoe (unwrap! (map-get? shoe-registry { user: tx-sender, shoe-id: shoe-id }) err-not-found))
    )
    (ok (map-set shoe-registry { user: tx-sender, shoe-id: shoe-id } {
      shoe-name: (get shoe-name shoe),
      registered-at: (get registered-at shoe),
      last-seen-distance: distance
    }))
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set contract-paused (not (var-get contract-paused))))
  )
)

;; Read-Only Functions
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles user))
)

(define-read-only (get-proximity-event (event-id uint))
  (ok (map-get? proximity-events event-id))
)

(define-read-only (get-intent-score (user principal))
  (ok (get intent-score (unwrap! (map-get? user-profiles user) err-not-found)))
)

(define-read-only (get-user-statistics (user principal))
  (ok (map-get? user-statistics user))
)

(define-read-only (get-shoe-info (user principal) (shoe-id uint))
  (ok (map-get? shoe-registry { user: user, shoe-id: shoe-id }))
)

(define-read-only (get-total-events)
  (ok (var-get total-events))
)

(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

(define-read-only (calculate-accountability-percentage (user principal))
  (match (map-get? user-profiles user)
    profile
      (let
        (
          (checks (get total-checks profile))
          (score (get intent-score profile))
          (max-possible (* checks weight-touching))
        )
        (if (is-eq checks u0)
          (ok u0)
          (ok (/ (* score u100) max-possible))
        )
      )
    err-not-found
  )
)
