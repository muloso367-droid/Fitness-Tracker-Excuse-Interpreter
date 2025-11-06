;; title: weather-or-wither-classifier
;; version: 1.0.0
;; summary: Distinguishes 'too windy' from 'too whiny'
;; description: Analyzes weather-related workout excuses and determines legitimacy

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-contract-paused (err u205))

;; Weather severity thresholds
(define-constant severity-extreme u90)
(define-constant severity-severe u70)
(define-constant severity-moderate u50)
(define-constant severity-mild u30)
(define-constant severity-negligible u10)

;; Excuse classifications
(define-constant class-legitimate u1)
(define-constant class-questionable u2)
(define-constant class-whiny u3)
(define-constant class-fraudulent u4)

;; Weather condition types
(define-constant weather-rain u1)
(define-constant weather-wind u2)
(define-constant weather-cold u3)
(define-constant weather-hot u4)
(define-constant weather-snow u5)
(define-constant weather-other u99)

;; Data Variables
(define-data-var total-excuses uint u0)
(define-data-var total-legitimate uint u0)
(define-data-var total-whiny uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map user-excuse-records
  principal
  {
    total-submissions: uint,
    legitimate-count: uint,
    whiny-count: uint,
    credibility-score: uint,
    last-submission-height: uint,
    registered-at: uint
  }
)

(define-map excuse-submissions
  uint
  {
    submitter: principal,
    excuse-text: (string-ascii 200),
    weather-condition: uint,
    severity-level: uint,
    classification: uint,
    timestamp: uint,
    block-height: uint
  }
)

(define-map weather-patterns
  { user: principal, condition: uint }
  {
    usage-count: uint,
    avg-severity: uint,
    legitimate-rate: uint,
    last-used: uint
  }
)

(define-map excuse-history
  principal
  {
    rain-excuses: uint,
    wind-excuses: uint,
    cold-excuses: uint,
    hot-excuses: uint,
    snow-excuses: uint,
    other-excuses: uint
  }
)

;; Private Functions
(define-private (classify-excuse (severity uint) (frequency uint))
  (if (>= severity severity-extreme)
    class-legitimate
    (if (>= severity severity-severe)
      (if (< frequency u3)
        class-legitimate
        class-questionable
      )
      (if (>= severity severity-moderate)
        (if (< frequency u5)
          class-questionable
          class-whiny
        )
        (if (>= frequency u7)
          class-fraudulent
          class-whiny
        )
      )
    )
  )
)

(define-private (calculate-credibility (legitimate uint) (whiny uint))
  (let
    (
      (total (+ legitimate whiny))
    )
    (if (is-eq total u0)
      u50
      (/ (* legitimate u100) total)
    )
  )
)

(define-private (increment-weather-condition (user principal) (condition uint))
  (let
    (
      (history (default-to
        { rain-excuses: u0, wind-excuses: u0, cold-excuses: u0,
          hot-excuses: u0, snow-excuses: u0, other-excuses: u0 }
        (map-get? excuse-history user)
      ))
    )
    (map-set excuse-history user
      (if (is-eq condition weather-rain)
        (merge history { rain-excuses: (+ (get rain-excuses history) u1) })
        (if (is-eq condition weather-wind)
          (merge history { wind-excuses: (+ (get wind-excuses history) u1) })
          (if (is-eq condition weather-cold)
            (merge history { cold-excuses: (+ (get cold-excuses history) u1) })
            (if (is-eq condition weather-hot)
              (merge history { hot-excuses: (+ (get hot-excuses history) u1) })
              (if (is-eq condition weather-snow)
                (merge history { snow-excuses: (+ (get snow-excuses history) u1) })
                (merge history { other-excuses: (+ (get other-excuses history) u1) })
              )
            )
          )
        )
      )
    )
    true
  )
)

(define-private (get-condition-frequency (user principal) (condition uint))
  (let
    (
      (history (default-to
        { rain-excuses: u0, wind-excuses: u0, cold-excuses: u0,
          hot-excuses: u0, snow-excuses: u0, other-excuses: u0 }
        (map-get? excuse-history user)
      ))
    )
    (if (is-eq condition weather-rain)
      (get rain-excuses history)
      (if (is-eq condition weather-wind)
        (get wind-excuses history)
        (if (is-eq condition weather-cold)
          (get cold-excuses history)
          (if (is-eq condition weather-hot)
            (get hot-excuses history)
            (if (is-eq condition weather-snow)
              (get snow-excuses history)
              (get other-excuses history)
            )
          )
        )
      )
    )
  )
)

(define-private (update-weather-pattern (user principal) (condition uint) (severity uint) (is-legit bool))
  (let
    (
      (pattern (default-to
        { usage-count: u0, avg-severity: u0, legitimate-rate: u0, last-used: u0 }
        (map-get? weather-patterns { user: user, condition: condition })
      ))
      (new-count (+ (get usage-count pattern) u1))
      (new-avg (/ (+ (* (get avg-severity pattern) (get usage-count pattern)) severity) new-count))
      (legit-count (if is-legit (+ u1 (/ (* (get legitimate-rate pattern) (get usage-count pattern)) u100)) 
                               (/ (* (get legitimate-rate pattern) (get usage-count pattern)) u100)))
      (new-rate (/ (* legit-count u100) new-count))
    )
    (map-set weather-patterns { user: user, condition: condition } {
      usage-count: new-count,
      avg-severity: new-avg,
      legitimate-rate: new-rate,
      last-used: block-height
    })
    true
  )
)

;; Public Functions
(define-public (register-user)
  (let
    (
      (existing (map-get? user-excuse-records tx-sender))
    )
    (asserts! (is-none existing) err-already-exists)
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (ok (map-set user-excuse-records tx-sender {
      total-submissions: u0,
      legitimate-count: u0,
      whiny-count: u0,
      credibility-score: u50,
      last-submission-height: block-height,
      registered-at: block-height
    }))
  )
)

(define-public (submit-excuse (excuse-text (string-ascii 200)) (condition uint) (severity uint))
  (let
    (
      (excuse-id (var-get total-excuses))
      (record (unwrap! (map-get? user-excuse-records tx-sender) err-not-found))
      (frequency (get-condition-frequency tx-sender condition))
      (classification (classify-excuse severity frequency))
      (is-legitimate (or (is-eq classification class-legitimate) 
                        (is-eq classification class-questionable)))
      (new-legitimate (if is-legitimate 
                        (+ (get legitimate-count record) u1)
                        (get legitimate-count record)))
      (new-whiny (if (not is-legitimate)
                   (+ (get whiny-count record) u1)
                   (get whiny-count record)))
      (new-credibility (calculate-credibility new-legitimate new-whiny))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (<= severity u100) err-invalid-input)
    (asserts! (<= condition weather-other) err-invalid-input)
    
    ;; Record excuse submission
    (map-set excuse-submissions excuse-id {
      submitter: tx-sender,
      excuse-text: excuse-text,
      weather-condition: condition,
      severity-level: severity,
      classification: classification,
      timestamp: block-height,
      block-height: block-height
    })
    
    ;; Update user record
    (map-set user-excuse-records tx-sender {
      total-submissions: (+ (get total-submissions record) u1),
      legitimate-count: new-legitimate,
      whiny-count: new-whiny,
      credibility-score: new-credibility,
      last-submission-height: block-height,
      registered-at: (get registered-at record)
    })
    
    ;; Update condition history
    (increment-weather-condition tx-sender condition)
    
    ;; Update weather pattern
    (update-weather-pattern tx-sender condition severity is-legitimate)
    
    ;; Update global counters
    (var-set total-excuses (+ excuse-id u1))
    (if is-legitimate
      (var-set total-legitimate (+ (var-get total-legitimate) u1))
      (var-set total-whiny (+ (var-get total-whiny) u1))
    )
    
    (ok { excuse-id: excuse-id, classification: classification })
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set contract-paused (not (var-get contract-paused))))
  )
)

;; Read-Only Functions
(define-read-only (get-user-record (user principal))
  (ok (map-get? user-excuse-records user))
)

(define-read-only (get-excuse (excuse-id uint))
  (ok (map-get? excuse-submissions excuse-id))
)

(define-read-only (get-user-credibility (user principal))
  (ok (get credibility-score (unwrap! (map-get? user-excuse-records user) err-not-found)))
)

(define-read-only (get-excuse-history (user principal))
  (ok (map-get? excuse-history user))
)

(define-read-only (get-weather-pattern (user principal) (condition uint))
  (ok (map-get? weather-patterns { user: user, condition: condition }))
)

(define-read-only (get-total-excuses)
  (ok (var-get total-excuses))
)

(define-read-only (get-global-statistics)
  (ok {
    total-excuses: (var-get total-excuses),
    total-legitimate: (var-get total-legitimate),
    total-whiny: (var-get total-whiny),
    legitimacy-rate: (if (is-eq (var-get total-excuses) u0)
                       u0
                       (/ (* (var-get total-legitimate) u100) (var-get total-excuses)))
  })
)

(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

(define-read-only (classify-user (user principal))
  (match (map-get? user-excuse-records user)
    record
      (let
        (
          (credibility (get credibility-score record))
        )
        (ok (if (>= credibility u80)
              "honest"
              (if (>= credibility u60)
                "sometimes-honest"
                (if (>= credibility u40)
                  "questionable"
                  "serial-whiner"
                )
              )
            )
        )
      )
    err-not-found
  )
)
