;; title: app-deletion-regret-recovery-system
;; version: 1.0.0
;; summary: Tracks the frequency of re-downloading apps within 24 hours of mindful deletion
;; description: A comprehensive system for analyzing the paradox of digital minimalism through app deletion and recovery patterns

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-INVALID-USER (err u101))
(define-constant ERR-INVALID-APP (err u102))
(define-constant ERR-DELETION-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-RECOVERED (err u104))
(define-constant ERR-INVALID-CONFIDENCE (err u105))
(define-constant ERR-INVALID-JUSTIFICATION (err u106))

;; Time constants (in blocks, approximately 10 minutes per block)
(define-constant REGRET-WINDOW u144) ;; 24 hours = 144 blocks
(define-constant EXTENDED-ANALYSIS-WINDOW u1008) ;; 7 days = 1008 blocks

;; Data Variables
(define-data-var total-deletions uint u0)
(define-data-var total-recoveries uint u0)
(define-data-var analysis-active bool true)
(define-data-var next-deletion-id uint u0)
(define-data-var next-recovery-id uint u0)

;; Data Maps
;; Track app deletions with comprehensive metadata
(define-map app-deletions 
  {user: principal, app-id: (string-ascii 64), deletion-id: uint}
  {
    deletion-block: uint,
    confidence-score: uint, ;; 1-10 scale of deletion confidence
    mindful-reason: (string-ascii 256),
    digital-detox-level: uint, ;; 1-5 scale of detox intensity
    previous-deletions: uint,
    expected-permanence: uint ;; 1-10 scale of expected permanence
  }
)

;; Track app recoveries (re-installations) with psychological metadata
(define-map app-recoveries
  {user: principal, app-id: (string-ascii 64), recovery-id: uint}
  {
    recovery-block: uint,
    original-deletion-id: uint,
    regret-intensity: uint, ;; 1-10 scale of regret felt
    justification-narrative: (string-ascii 512),
    shame-level: uint, ;; 1-10 scale of shame experienced
    rationalization-type: uint ;; categorized excuse type (1-10)
  }
)

;; User statistics and behavioral patterns
(define-map user-deletion-stats
  principal
  {
    total-deletions: uint,
    total-recoveries: uint,
    current-streak: uint, ;; current successful deletion streak
    longest-streak: uint,
    average-confidence: uint,
    paradox-intensity: uint ;; calculated irony metric (0-100)
  }
)

;; App-specific pattern analysis
(define-map app-pattern-analysis
  (string-ascii 64)
  {
    total-deletions: uint,
    total-recoveries: uint,
    average-recovery-time: uint,
    addiction-coefficient: uint, ;; 0-100 scale
    most-common-excuse: uint
  }
)

;; Justification categorization mapping
(define-map justification-categories
  uint
  (string-ascii 128)
)

;; Public functions

;; Record a mindful app deletion
(define-public (record-app-deletion 
    (app-id (string-ascii 64))
    (confidence-score uint)
    (mindful-reason (string-ascii 256))
    (digital-detox-level uint)
    (expected-permanence uint))
  (let
    (
      (deletion-id (var-get next-deletion-id))
      (current-block stacks-block-height)
      (user-stats (default-to 
        {total-deletions: u0, total-recoveries: u0, current-streak: u0, longest-streak: u0, average-confidence: u0, paradox-intensity: u0}
        (map-get? user-deletion-stats tx-sender)
      ))
      (previous-deletions (get total-deletions user-stats))
    )
    (asserts! (and (>= confidence-score u1) (<= confidence-score u10)) ERR-INVALID-CONFIDENCE)
    (asserts! (and (>= digital-detox-level u1) (<= digital-detox-level u5)) ERR-INVALID-CONFIDENCE)
    (asserts! (and (>= expected-permanence u1) (<= expected-permanence u10)) ERR-INVALID-CONFIDENCE)
    
    ;; Store the deletion record
    (map-set app-deletions
      {user: tx-sender, app-id: app-id, deletion-id: deletion-id}
      {
        deletion-block: current-block,
        confidence-score: confidence-score,
        mindful-reason: mindful-reason,
        digital-detox-level: digital-detox-level,
        previous-deletions: previous-deletions,
        expected-permanence: expected-permanence
      }
    )
    
    ;; Update user statistics
    (map-set user-deletion-stats tx-sender
      (merge user-stats {
        total-deletions: (+ (get total-deletions user-stats) u1),
        current-streak: (+ (get current-streak user-stats) u1),
        average-confidence: (/ (+ (* (get average-confidence user-stats) previous-deletions) confidence-score) (+ previous-deletions u1))
      })
    )
    
    ;; Update global counters
    (var-set next-deletion-id (+ deletion-id u1))
    (var-set total-deletions (+ (var-get total-deletions) u1))
    
    ;; Update app-specific analysis
    (update-app-deletion-stats app-id)
    
    (ok deletion-id)
  )
)

;; Record an app recovery (re-installation)
(define-public (record-app-recovery
    (app-id (string-ascii 64))
    (deletion-id uint)
    (regret-intensity uint)
    (justification-narrative (string-ascii 512))
    (shame-level uint)
    (rationalization-type uint))
  (let
    (
      (recovery-id (var-get next-recovery-id))
      (current-block stacks-block-height)
      (deletion-record (unwrap! (map-get? app-deletions {user: tx-sender, app-id: app-id, deletion-id: deletion-id}) ERR-DELETION-NOT-FOUND))
      (deletion-block (get deletion-block deletion-record))
      (user-stats (default-to 
        {total-deletions: u0, total-recoveries: u0, current-streak: u0, longest-streak: u0, average-confidence: u0, paradox-intensity: u0}
        (map-get? user-deletion-stats tx-sender)
      ))
    )
    (asserts! (and (>= regret-intensity u1) (<= regret-intensity u10)) ERR-INVALID-CONFIDENCE)
    (asserts! (and (>= shame-level u1) (<= shame-level u10)) ERR-INVALID-CONFIDENCE)
    (asserts! (and (>= rationalization-type u1) (<= rationalization-type u10)) ERR-INVALID-JUSTIFICATION)
    
    ;; Check if already recovered
    (asserts! (is-none (map-get? app-recoveries {user: tx-sender, app-id: app-id, recovery-id: recovery-id})) ERR-ALREADY-RECOVERED)
    
    ;; Store the recovery record
    (map-set app-recoveries
      {user: tx-sender, app-id: app-id, recovery-id: recovery-id}
      {
        recovery-block: current-block,
        original-deletion-id: deletion-id,
        regret-intensity: regret-intensity,
        justification-narrative: justification-narrative,
        shame-level: shame-level,
        rationalization-type: rationalization-type
      }
    )
    
    ;; Calculate paradox intensity (higher when confident deletion quickly recovered)
    (let ((paradox-boost (calculate-paradox-intensity deletion-record current-block deletion-block)))
      ;; Update user statistics
      (map-set user-deletion-stats tx-sender
        (merge user-stats {
          total-recoveries: (+ (get total-recoveries user-stats) u1),
          current-streak: u0, ;; streak broken
          paradox-intensity: (if (< (+ (get paradox-intensity user-stats) paradox-boost) u100)
                              (+ (get paradox-intensity user-stats) paradox-boost)
                              u100)
        })
      )
    )
    
    ;; Update global counters
    (var-set next-recovery-id (+ recovery-id u1))
    (var-set total-recoveries (+ (var-get total-recoveries) u1))
    
    ;; Update app-specific recovery stats
    (update-app-recovery-stats app-id current-block deletion-block)
    
    (ok recovery-id)
  )
)

;; Initialize justification categories (admin only)
(define-public (initialize-justification-categories)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (map-set justification-categories u1 "Work necessity - suddenly became essential")
    (map-set justification-categories u2 "Social pressure - friends insisted I need it")
    (map-set justification-categories u3 "FOMO intensification - missing important updates")
    (map-set justification-categories u4 "Productivity paradox - needed for minimalism")
    (map-set justification-categories u5 "Emergency rationalization - just this once")
    (map-set justification-categories u6 "Mindfulness requires connection - spiritual bypass")
    (map-set justification-categories u7 "Research purposes - studying digital behavior")
    (map-set justification-categories u8 "Temporary use only - definitely deleting later")
    (map-set justification-categories u9 "Digital wellness requires balance - not extremes")
    (map-set justification-categories u10 "Tool optimization - finding the right minimal setup")
    (ok true)
  )
)

;; Read-only functions

;; Get user deletion statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-deletion-stats user)
)

;; Get app pattern analysis
(define-read-only (get-app-analysis (app-id (string-ascii 64)))
  (map-get? app-pattern-analysis app-id)
)

;; Calculate regret probability for a deletion
(define-read-only (calculate-regret-probability (confidence-score uint) (previous-deletions uint))
  (let
    (
      (confidence-factor (- u10 confidence-score))
      (history-factor (if (< previous-deletions u10) previous-deletions u10))
      (base-probability u30)
    )
    (+ base-probability (* confidence-factor u5) (* history-factor u3))
  )
)

;; Get global system statistics
(define-read-only (get-global-stats)
  {
    total-deletions: (var-get total-deletions),
    total-recoveries: (var-get total-recoveries),
    overall-regret-rate: (if (> (var-get total-deletions) u0) 
                          (/ (* (var-get total-recoveries) u100) (var-get total-deletions)) 
                          u0),
    analysis-active: (var-get analysis-active)
  }
)

;; Check if deletion occurred within regret window
(define-read-only (is-within-regret-window (deletion-block uint))
  (<= (- stacks-block-height deletion-block) REGRET-WINDOW)
)

;; Get justification category description
(define-read-only (get-justification-category (category-id uint))
  (map-get? justification-categories category-id)
)

;; Private functions

;; Calculate paradox intensity based on deletion confidence and recovery time
(define-private (calculate-paradox-intensity (deletion-record {deletion-block: uint, confidence-score: uint, mindful-reason: (string-ascii 256), digital-detox-level: uint, previous-deletions: uint, expected-permanence: uint}) (recovery-block uint) (deletion-block uint))
  (let
    (
      (time-diff (- recovery-block deletion-block))
      (confidence (get confidence-score deletion-record))
      (permanence-expectation (get expected-permanence deletion-record))
      (detox-level (get digital-detox-level deletion-record))
    )
    ;; Higher paradox when: high confidence + high permanence + quick recovery + high detox level
    (if (<= time-diff REGRET-WINDOW)
      (+ (* confidence u2) (* permanence-expectation u2) (* detox-level u3) u10)
      (+ (* confidence u1) (* permanence-expectation u1) (* detox-level u1) u5)
    )
  )
)

;; Update app-specific deletion statistics
(define-private (update-app-deletion-stats (app-id (string-ascii 64)))
  (let
    (
      (current-stats (default-to 
        {total-deletions: u0, total-recoveries: u0, average-recovery-time: u0, addiction-coefficient: u0, most-common-excuse: u0}
        (map-get? app-pattern-analysis app-id)
      ))
    )
    (map-set app-pattern-analysis app-id
      (merge current-stats {
        total-deletions: (+ (get total-deletions current-stats) u1)
      })
    )
  )
)

;; Update app-specific recovery statistics
(define-private (update-app-recovery-stats (app-id (string-ascii 64)) (recovery-block uint) (deletion-block uint))
  (let
    (
      (current-stats (default-to 
        {total-deletions: u0, total-recoveries: u0, average-recovery-time: u0, addiction-coefficient: u0, most-common-excuse: u0}
        (map-get? app-pattern-analysis app-id)
      ))
      (recovery-time (- recovery-block deletion-block))
      (total-app-recoveries (get total-recoveries current-stats))
      (current-avg-time (get average-recovery-time current-stats))
    )
    (map-set app-pattern-analysis app-id
      (merge current-stats {
        total-recoveries: (+ total-app-recoveries u1),
        average-recovery-time: (if (> total-app-recoveries u0)
                                (/ (+ (* current-avg-time total-app-recoveries) recovery-time) (+ total-app-recoveries u1))
                                recovery-time),
        addiction-coefficient: (if (< (+ (get addiction-coefficient current-stats) (if (<= recovery-time REGRET-WINDOW) u10 u5)) u100)
                                (+ (get addiction-coefficient current-stats) (if (<= recovery-time REGRET-WINDOW) u10 u5))
                                u100)
      })
    )
  )
)

