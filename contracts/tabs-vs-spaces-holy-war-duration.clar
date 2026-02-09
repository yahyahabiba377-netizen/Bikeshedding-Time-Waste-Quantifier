;; title: tabs-vs-spaces-holy-war-duration
;; version: 1.0.0
;; summary: Tracks time wasted on formatting debates that automated tools solve instantly
;; description: A smart contract to measure and quantify productivity loss from bikeshedding
;;              on trivial formatting decisions like tabs vs spaces, semicolons, etc.

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-DURATION (err u101))
(define-constant ERR-INVALID-PARTICIPANTS (err u102))
(define-constant ERR-DEBATE-NOT-FOUND (err u103))
(define-constant ERR-TOPIC-TOO-LONG (err u104))
(define-constant ERR-RESOLUTION-TOO-LONG (err u105))
(define-constant ERR-INVALID-DEBATE-ID (err u106))

(define-constant MAX-TOPIC-LENGTH u100)
(define-constant MAX-RESOLUTION-LENGTH u100)
(define-constant MIN-PARTICIPANTS u1)
(define-constant MAX-PARTICIPANTS u1000)

;; Data Variables
(define-data-var debate-counter uint u0)
(define-data-var total-time-wasted uint u0)
(define-data-var total-debates uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map debates
  { debate-id: uint }
  {
    topic: (string-ascii 100),
    duration-minutes: uint,
    participant-count: uint,
    resolution: (string-ascii 100),
    logged-by: principal,
    block-height: uint,
    timestamp: uint
  }
)

(define-map debate-topics
  { topic-hash: (buff 32) }
  { count: uint, total-duration: uint }
)

(define-map user-debates
  { user: principal }
  { debate-count: uint, total-time: uint }
)

(define-map debate-participants
  { debate-id: uint, participant-index: uint }
  { participant: principal }
)

;; Private Functions

(define-private (hash-topic (topic (string-ascii 100)))
  (sha256 (unwrap-panic (to-consensus-buff? topic)))
)

(define-private (validate-topic-length (topic (string-ascii 100)))
  (let ((topic-len (len topic)))
    (and (> topic-len u0) (<= topic-len MAX-TOPIC-LENGTH))
  )
)

(define-private (validate-resolution-length (resolution (string-ascii 100)))
  (let ((res-len (len resolution)))
    (and (> res-len u0) (<= res-len MAX-RESOLUTION-LENGTH))
  )
)

(define-private (validate-participant-count (count uint))
  (and (>= count MIN-PARTICIPANTS) (<= count MAX-PARTICIPANTS))
)

(define-private (update-topic-stats (topic (string-ascii 100)) (duration uint))
  (let (
    (topic-hash (hash-topic topic))
    (current-stats (default-to { count: u0, total-duration: u0 } 
                    (map-get? debate-topics { topic-hash: topic-hash })))
  )
    (map-set debate-topics
      { topic-hash: topic-hash }
      { 
        count: (+ (get count current-stats) u1),
        total-duration: (+ (get total-duration current-stats) duration)
      }
    )
    true
  )
)

(define-private (update-user-stats (user principal) (duration uint))
  (let (
    (current-stats (default-to { debate-count: u0, total-time: u0 } 
                    (map-get? user-debates { user: user })))
  )
    (map-set user-debates
      { user: user }
      { 
        debate-count: (+ (get debate-count current-stats) u1),
        total-time: (+ (get total-time current-stats) duration)
      }
    )
    true
  )
)

;; Public Functions

(define-public (log-debate 
    (topic (string-ascii 100))
    (duration-minutes uint)
    (participant-count uint)
    (resolution (string-ascii 100))
  )
  (begin
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (validate-topic-length topic) ERR-TOPIC-TOO-LONG)
    (asserts! (validate-resolution-length resolution) ERR-RESOLUTION-TOO-LONG)
    (asserts! (> duration-minutes u0) ERR-INVALID-DURATION)
    (asserts! (validate-participant-count participant-count) ERR-INVALID-PARTICIPANTS)
    
    (let (
      (new-debate-id (+ (var-get debate-counter) u1))
    )
      ;; Store debate details
      (map-set debates
        { debate-id: new-debate-id }
        {
          topic: topic,
          duration-minutes: duration-minutes,
          participant-count: participant-count,
          resolution: resolution,
          logged-by: tx-sender,
          block-height: burn-block-height,
          timestamp: stacks-block-height
        }
      )
      
      ;; Update counters
      (var-set debate-counter new-debate-id)
      (var-set total-debates (+ (var-get total-debates) u1))
      (var-set total-time-wasted (+ (var-get total-time-wasted) duration-minutes))
      
      ;; Update topic and user statistics
      (update-topic-stats topic duration-minutes)
      (update-user-stats tx-sender duration-minutes)
      
      (ok new-debate-id)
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

(define-read-only (get-debate (debate-id uint))
  (ok (map-get? debates { debate-id: debate-id }))
)

(define-read-only (get-total-time-wasted)
  (ok (var-get total-time-wasted))
)

(define-read-only (get-total-debates)
  (ok (var-get total-debates))
)

(define-read-only (get-debate-counter)
  (ok (var-get debate-counter))
)

(define-read-only (get-average-debate-duration)
  (let (
    (total-debates-count (var-get total-debates))
    (total-time (var-get total-time-wasted))
  )
    (if (> total-debates-count u0)
      (ok (/ total-time total-debates-count))
      (ok u0)
    )
  )
)

(define-read-only (get-topic-stats (topic (string-ascii 100)))
  (let (
    (topic-hash (hash-topic topic))
  )
    (ok (map-get? debate-topics { topic-hash: topic-hash }))
  )
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-debates { user: user }))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

(define-read-only (calculate-productivity-loss (hourly-rate uint))
  (let (
    (total-minutes (var-get total-time-wasted))
    (total-hours (/ total-minutes u60))
  )
    (ok (* total-hours hourly-rate))
  )
)

