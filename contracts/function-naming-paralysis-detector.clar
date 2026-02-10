;; title: function-naming-paralysis-detector
;; version: 1.0.0
;; summary: Tracks time spent overthinking function and variable names
;; description: Measures decision paralysis when developers contemplate names like
;;              'handleClickOnButtonForUserProfileUpdate' before settling on 'updateProfile'

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-DURATION (err u201))
(define-constant ERR-SESSION-NOT-FOUND (err u202))
(define-constant ERR-NAME-TOO-LONG (err u203))
(define-constant ERR-NAME-TOO-SHORT (err u204))
(define-constant ERR-INVALID-SESSION-ID (err u205))
(define-constant ERR-CONTRACT-PAUSED (err u206))

(define-constant MAX-NAME-LENGTH u200)
(define-constant MIN-NAME-LENGTH u1)
(define-constant OVERTHINKING-THRESHOLD u30) ;; 30 minutes is considered overthinking

;; Data Variables
(define-data-var session-counter uint u0)
(define-data-var total-contemplation-time uint u0)
(define-data-var total-sessions uint u0)
(define-data-var overthinking-sessions uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map naming-sessions
  { session-id: uint }
  {
    original-name: (string-ascii 200),
    final-name: (string-ascii 200),
    duration-minutes: uint,
    developer: principal,
    block-height: uint,
    timestamp: uint,
    overthinking: bool
  }
)

(define-map developer-stats
  { developer: principal }
  { 
    session-count: uint, 
    total-time: uint,
    overthinking-count: uint,
    average-time: uint
  }
)

(define-map name-length-analysis
  { length-bucket: uint } ;; 0-20, 21-40, 41-60, etc.
  { count: uint, avg-duration: uint, total-duration: uint }
)

(define-map session-tags
  { session-id: uint }
  { tags: (list 5 (string-ascii 50)) }
)

;; Private Functions

(define-private (validate-name-length (name (string-ascii 200)))
  (let ((name-len (len name)))
    (and (>= name-len MIN-NAME-LENGTH) (<= name-len MAX-NAME-LENGTH))
  )
)

(define-private (is-overthinking (duration uint))
  (>= duration OVERTHINKING-THRESHOLD)
)

(define-private (get-length-bucket (name-length uint))
  (/ name-length u20) ;; Buckets: 0-19, 20-39, 40-59, etc.
)

(define-private (update-length-analysis (name-length uint) (duration uint))
  (let (
    (bucket (get-length-bucket name-length))
    (current-stats (default-to 
      { count: u0, avg-duration: u0, total-duration: u0 } 
      (map-get? name-length-analysis { length-bucket: bucket })))
    (new-count (+ (get count current-stats) u1))
    (new-total (+ (get total-duration current-stats) duration))
  )
    (map-set name-length-analysis
      { length-bucket: bucket }
      { 
        count: new-count,
        avg-duration: (/ new-total new-count),
        total-duration: new-total
      }
    )
    true
  )
)

(define-private (update-developer-stats (developer principal) (duration uint) (overthinking bool))
  (let (
    (current-stats (default-to 
      { session-count: u0, total-time: u0, overthinking-count: u0, average-time: u0 } 
      (map-get? developer-stats { developer: developer })))
    (new-count (+ (get session-count current-stats) u1))
    (new-total-time (+ (get total-time current-stats) duration))
    (new-overthinking (if overthinking 
                        (+ (get overthinking-count current-stats) u1)
                        (get overthinking-count current-stats)))
  )
    (map-set developer-stats
      { developer: developer }
      { 
        session-count: new-count,
        total-time: new-total-time,
        overthinking-count: new-overthinking,
        average-time: (/ new-total-time new-count)
      }
    )
    true
  )
)

;; Public Functions

(define-public (log-naming-session
    (original-name (string-ascii 200))
    (final-name (string-ascii 200))
    (duration-minutes uint)
  )
  (begin
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (validate-name-length original-name) ERR-NAME-TOO-LONG)
    (asserts! (validate-name-length final-name) ERR-NAME-TOO-LONG)
    (asserts! (> duration-minutes u0) ERR-INVALID-DURATION)
    
    (let (
      (new-session-id (+ (var-get session-counter) u1))
      (overthinking (is-overthinking duration-minutes))
    )
      ;; Store session details
      (map-set naming-sessions
        { session-id: new-session-id }
        {
          original-name: original-name,
          final-name: final-name,
          duration-minutes: duration-minutes,
          developer: tx-sender,
          block-height: burn-block-height,
          timestamp: stacks-block-height,
          overthinking: overthinking
        }
      )
      
      ;; Update counters
      (var-set session-counter new-session-id)
      (var-set total-sessions (+ (var-get total-sessions) u1))
      (var-set total-contemplation-time (+ (var-get total-contemplation-time) duration-minutes))
      
      (if overthinking
        (var-set overthinking-sessions (+ (var-get overthinking-sessions) u1))
        true
      )
      
      ;; Update statistics
      (update-developer-stats tx-sender duration-minutes overthinking)
      (update-length-analysis (len original-name) duration-minutes)
      
      (ok new-session-id)
    )
  )
)

(define-public (add-session-tags (session-id uint) (tags (list 5 (string-ascii 50))))
  (begin
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (<= session-id (var-get session-counter)) ERR-INVALID-SESSION-ID)
    
    (match (map-get? naming-sessions { session-id: session-id })
      session-data
        (begin
          (asserts! (is-eq (get developer session-data) tx-sender) ERR-NOT-AUTHORIZED)
          (map-set session-tags { session-id: session-id } { tags: tags })
          (ok true)
        )
      ERR-SESSION-NOT-FOUND
    )
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-session (session-id uint))
  (ok (map-get? naming-sessions { session-id: session-id }))
)

(define-read-only (get-session-tags (session-id uint))
  (ok (map-get? session-tags { session-id: session-id }))
)

(define-read-only (get-total-contemplation-time)
  (ok (var-get total-contemplation-time))
)

(define-read-only (get-total-sessions)
  (ok (var-get total-sessions))
)

(define-read-only (get-overthinking-sessions)
  (ok (var-get overthinking-sessions))
)

(define-read-only (get-session-counter)
  (ok (var-get session-counter))
)

(define-read-only (get-average-contemplation-time)
  (let (
    (total-sessions-count (var-get total-sessions))
    (total-time (var-get total-contemplation-time))
  )
    (if (> total-sessions-count u0)
      (ok (/ total-time total-sessions-count))
      (ok u0)
    )
  )
)

(define-read-only (get-overthinking-percentage)
  (let (
    (total (var-get total-sessions))
    (overthinking (var-get overthinking-sessions))
  )
    (if (> total u0)
      (ok (/ (* overthinking u100) total))
      (ok u0)
    )
  )
)

(define-read-only (get-developer-stats (developer principal))
  (ok (map-get? developer-stats { developer: developer }))
)

(define-read-only (get-length-bucket-stats (bucket uint))
  (ok (map-get? name-length-analysis { length-bucket: bucket }))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

(define-read-only (calculate-time-waste-cost (hourly-rate uint))
  (let (
    (total-minutes (var-get total-contemplation-time))
    (total-hours (/ total-minutes u60))
  )
    (ok (* total-hours hourly-rate))
  )
)

(define-read-only (get-efficiency-score (developer principal))
  (match (map-get? developer-stats { developer: developer })
    stats
      (let (
        (avg-time (get average-time stats))
        (overthinking-count (get overthinking-count stats))
        (session-count (get session-count stats))
      )
        (if (> session-count u0)
          (let (
            (overthinking-ratio (/ (* overthinking-count u100) session-count))
            (time-score (if (<= avg-time u10) u100 
                          (if (<= avg-time u20) u75
                            (if (<= avg-time u30) u50 u25))))
          )
            (ok (- u100 (/ overthinking-ratio u2)))
          )
          (ok u100)
        )
      )
    (ok u100)
  )
)

