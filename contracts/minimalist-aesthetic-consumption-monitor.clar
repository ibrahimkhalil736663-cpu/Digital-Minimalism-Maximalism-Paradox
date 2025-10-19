;; title: minimalist-aesthetic-consumption-monitor
;; version: 1.0.0
;; summary: Measures the irony of purchasing multiple books about owning less stuff
;; description: Tracks the accumulation paradox in minimalism culture by monitoring consumption patterns of simplicity-themed products and content

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u200))
(define-constant ERR-INVALID-USER (err u201))
(define-constant ERR-INVALID-PURCHASE (err u202))
(define-constant ERR-INVALID-CATEGORY (err u203))
(define-constant ERR-INVALID-PRICE (err u204))
(define-constant ERR-INVALID-IRONY-SCORE (err u205))
(define-constant ERR-PURCHASE-NOT-FOUND (err u206))

;; Irony calculation constants
(define-constant BASE-IRONY-THRESHOLD u50)
(define-constant MAX-IRONY-SCORE u100)
(define-constant ACCUMULATION-MULTIPLIER u5)
(define-constant ADVOCACY-CONTRADICTION-BONUS u20)

;; Time constants for tracking patterns
(define-constant CONSUMPTION-ANALYSIS-WINDOW u4032) ;; 4 weeks = 4032 blocks
(define-constant BINGE-PURCHASE-WINDOW u144) ;; 24 hours = 144 blocks

;; Data Variables
(define-data-var total-purchases uint u0)
(define-data-var total-users uint u0)
(define-data-var global-irony-index uint u0)
(define-data-var next-purchase-id uint u0)

;; Data Maps
;; Track minimalism-themed purchases with detailed metadata
(define-map minimalism-purchases
  {user: principal, purchase-id: uint}
  {
    purchase-block: uint,
    category-id: uint, ;; type of minimalism content/product
    price-paid: uint, ;; in micro-STX
    item-title: (string-ascii 256),
    justification-reason: (string-ascii 512),
    self-awareness-level: uint, ;; 1-10 scale of user's awareness of irony
    advocacy-intensity: uint, ;; 1-10 scale of how much they preach minimalism
    collection-size-before: uint, ;; number of similar items already owned
    intended-use: uint ;; categorized intended use (1-10)
  }
)

;; User consumption patterns and psychological profiles
(define-map user-consumption-profiles
  principal
  {
    total-purchases: uint,
    total-spent: uint,
    irony-accumulation-score: uint, ;; 0-100 scale
    favorite-category: uint,
    peak-consumption-period: uint, ;; block height of highest consumption
    self-contradiction-level: uint, ;; 0-100 scale
    awareness-evolution: uint, ;; tracking if awareness increases over time
    current-collection-size: uint
  }
)

;; Category-specific consumption analysis
(define-map category-consumption-stats
  uint
  {
    total-purchases: uint,
    average-price: uint,
    total-revenue: uint,
    irony-coefficient: uint, ;; how inherently ironic this category is
    most-common-justification: uint,
    accumulation-tendency: uint ;; tendency for users to buy multiple in this category
  }
)

;; Minimalism advocacy tracking (public statements vs. private consumption)
(define-map advocacy-vs-consumption
  principal
  {
    public-minimalism-posts: uint,
    private-consumption-score: uint,
    hypocrisy-index: uint, ;; calculated contradiction metric
    last-advocacy-block: uint,
    last-purchase-block: uint,
    temporal-contradiction-score: uint ;; buying right after advocating
  }
)

;; Product category definitions
(define-map product-categories
  uint
  {
    category-name: (string-ascii 128),
    base-irony-level: uint, ;; inherent irony of buying this category
    typical-price-range: uint,
    accumulation-factor: uint ;; how likely people are to buy multiples
  }
)

;; Justification patterns mapping
(define-map justification-patterns
  uint
  (string-ascii 256)
)

;; Temporal consumption patterns (binge buying detection)
(define-map consumption-binges
  {user: principal, binge-id: uint}
  {
    start-block: uint,
    end-block: uint,
    items-purchased: uint,
    total-spent: uint,
    trigger-event: (string-ascii 256),
    post-binge-regret-level: uint
  }
)

(define-data-var next-binge-id uint u0)

;; Public functions

;; Record a minimalism-themed purchase
(define-public (record-minimalism-purchase
    (category-id uint)
    (price-paid uint)
    (item-title (string-ascii 256))
    (justification-reason (string-ascii 512))
    (self-awareness-level uint)
    (advocacy-intensity uint)
    (collection-size-before uint)
    (intended-use uint))
  (let
    (
      (purchase-id (var-get next-purchase-id))
      (current-block stacks-block-height)
      (user-profile (default-to 
        {total-purchases: u0, total-spent: u0, irony-accumulation-score: u0, favorite-category: u0, peak-consumption-period: u0, self-contradiction-level: u0, awareness-evolution: u0, current-collection-size: u0}
        (map-get? user-consumption-profiles tx-sender)
      ))
    )
    ;; Input validation
    (asserts! (and (>= category-id u1) (<= category-id u20)) ERR-INVALID-CATEGORY)
    (asserts! (> price-paid u0) ERR-INVALID-PRICE)
    (asserts! (and (>= self-awareness-level u1) (<= self-awareness-level u10)) ERR-INVALID-IRONY-SCORE)
    (asserts! (and (>= advocacy-intensity u1) (<= advocacy-intensity u10)) ERR-INVALID-IRONY-SCORE)
    (asserts! (and (>= intended-use u1) (<= intended-use u10)) ERR-INVALID-CATEGORY)
    
    ;; Store purchase record
    (map-set minimalism-purchases
      {user: tx-sender, purchase-id: purchase-id}
      {
        purchase-block: current-block,
        category-id: category-id,
        price-paid: price-paid,
        item-title: item-title,
        justification-reason: justification-reason,
        self-awareness-level: self-awareness-level,
        advocacy-intensity: advocacy-intensity,
        collection-size-before: collection-size-before,
        intended-use: intended-use
      }
    )
    
    ;; Calculate irony score for this purchase
    (let ((purchase-irony (calculate-purchase-irony category-id collection-size-before advocacy-intensity self-awareness-level)))
      ;; Update user profile
      (map-set user-consumption-profiles tx-sender
        (merge user-profile {
          total-purchases: (+ (get total-purchases user-profile) u1),
          total-spent: (+ (get total-spent user-profile) price-paid),
          irony-accumulation-score: (if (< (+ (get irony-accumulation-score user-profile) purchase-irony) MAX-IRONY-SCORE)
                                      (+ (get irony-accumulation-score user-profile) purchase-irony)
                                      MAX-IRONY-SCORE),
          current-collection-size: (+ (get current-collection-size user-profile) u1),
          favorite-category: (if (> (get total-purchases user-profile) u0) 
                              (get favorite-category user-profile) 
                              category-id)
        })
      )
    )
    
    ;; Update category statistics
    (update-category-stats category-id price-paid)
    
    ;; Check for binge purchasing pattern
    (detect-consumption-binge tx-sender current-block price-paid)
    
    ;; Update global statistics
    (var-set next-purchase-id (+ purchase-id u1))
    (var-set total-purchases (+ (var-get total-purchases) u1))
    
    (ok purchase-id)
  )
)

;; Record public minimalism advocacy (blog posts, social media, etc.)
(define-public (record-minimalism-advocacy (advocacy-intensity uint) (platform (string-ascii 64)))
  (let
    (
      (current-block stacks-block-height)
      (advocacy-data (default-to 
        {public-minimalism-posts: u0, private-consumption-score: u0, hypocrisy-index: u0, last-advocacy-block: u0, last-purchase-block: u0, temporal-contradiction-score: u0}
        (map-get? advocacy-vs-consumption tx-sender)
      ))
      (user-profile (map-get? user-consumption-profiles tx-sender))
    )
    (asserts! (and (>= advocacy-intensity u1) (<= advocacy-intensity u10)) ERR-INVALID-IRONY-SCORE)
    
    ;; Calculate hypocrisy index if user has made purchases
    (let ((hypocrisy-update (if (is-some user-profile)
                             (calculate-hypocrisy-index 
                               (get irony-accumulation-score (unwrap-panic user-profile))
                               advocacy-intensity
                               (get last-purchase-block advocacy-data)
                               current-block)
                             u0)))
      
      ;; Update advocacy tracking
      (map-set advocacy-vs-consumption tx-sender
        (merge advocacy-data {
          public-minimalism-posts: (+ (get public-minimalism-posts advocacy-data) u1),
          hypocrisy-index: (if (< hypocrisy-update MAX-IRONY-SCORE) hypocrisy-update MAX-IRONY-SCORE),
          last-advocacy-block: current-block,
          temporal-contradiction-score: (if (and (> (get last-purchase-block advocacy-data) u0)
                                                 (<= (- current-block (get last-purchase-block advocacy-data)) u144))
                                           (+ (get temporal-contradiction-score advocacy-data) u10)
                                           (get temporal-contradiction-score advocacy-data))
        })
      )
    )
    
    (ok true)
  )
)

;; Initialize product categories (admin only)
(define-public (initialize-product-categories)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    
    ;; Books and literature about minimalism
    (map-set product-categories u1 {category-name: "Minimalism Books", base-irony-level: u40, typical-price-range: u15, accumulation-factor: u8})
    (map-set product-categories u2 {category-name: "Digital Minimalism Apps", base-irony-level: u60, typical-price-range: u5, accumulation-factor: u9})
    (map-set product-categories u3 {category-name: "Organization Products", base-irony-level: u70, typical-price-range: u25, accumulation-factor: u7})
    (map-set product-categories u4 {category-name: "Minimalist Furniture", base-irony-level: u30, typical-price-range: u200, accumulation-factor: u4})
    (map-set product-categories u5 {category-name: "Mindfulness Subscriptions", base-irony-level: u45, typical-price-range: u12, accumulation-factor: u6})
    (map-set product-categories u6 {category-name: "Decluttering Courses", base-irony-level: u55, typical-price-range: u99, accumulation-factor: u5})
    (map-set product-categories u7 {category-name: "Minimalist Planners", base-irony-level: u65, typical-price-range: u35, accumulation-factor: u8})
    (map-set product-categories u8 {category-name: "Simple Living Magazines", base-irony-level: u50, typical-price-range: u8, accumulation-factor: u9})
    (map-set product-categories u9 {category-name: "Digital Detox Retreats", base-irony-level: u35, typical-price-range: u500, accumulation-factor: u3})
    (map-set product-categories u10 {category-name: "Minimalist Wardrobe Items", base-irony-level: u40, typical-price-range: u75, accumulation-factor: u6})
    
    (ok true)
  )
)

;; Initialize justification patterns (admin only)
(define-public (initialize-justification-patterns)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    
    (map-set justification-patterns u1 "This will help me minimize better - investment in simplicity")
    (map-set justification-patterns u2 "I need to research minimalism thoroughly before practicing it")
    (map-set justification-patterns u3 "Quality over quantity - this expensive item will replace many cheap ones")
    (map-set justification-patterns u4 "Supporting the minimalism community and creators")
    (map-set justification-patterns u5 "One-time purchase to achieve permanent simplification")
    (map-set justification-patterns u6 "Learning from multiple perspectives to find my unique minimal path")
    (map-set justification-patterns u7 "Minimalism requires the right tools - professional approach")
    (map-set justification-patterns u8 "Gift for someone else to introduce them to minimalism")
    (map-set justification-patterns u9 "Backup/replacement for when current minimal setup fails")
    (map-set justification-patterns u10 "Seasonal minimalism - different tools for different times")
    
    (ok true)
  )
)

;; Read-only functions

;; Get user consumption profile
(define-read-only (get-user-consumption-profile (user principal))
  (map-get? user-consumption-profiles user)
)

;; Get user advocacy vs consumption data
(define-read-only (get-advocacy-analysis (user principal))
  (map-get? advocacy-vs-consumption user)
)

;; Get category consumption statistics
(define-read-only (get-category-stats (category-id uint))
  (map-get? category-consumption-stats category-id)
)

;; Calculate user's irony index
(define-read-only (calculate-user-irony-index (user principal))
  (let
    (
      (consumption-profile (map-get? user-consumption-profiles user))
      (advocacy-data (map-get? advocacy-vs-consumption user))
    )
    (if (and (is-some consumption-profile) (is-some advocacy-data))
      (let
        (
          (consumption-score (get irony-accumulation-score (unwrap-panic consumption-profile)))
          (advocacy-posts (get public-minimalism-posts (unwrap-panic advocacy-data)))
          (hypocrisy (get hypocrisy-index (unwrap-panic advocacy-data)))
        )
        (+ consumption-score 
           (if (< (* advocacy-posts u3) u30) (* advocacy-posts u3) u30)
           (if (< hypocrisy u40) hypocrisy u40))
      )
      u0
    )
  )
)

;; Get global consumption statistics
(define-read-only (get-global-consumption-stats)
  {
    total-purchases: (var-get total-purchases),
    total-users: (var-get total-users),
    global-irony-index: (var-get global-irony-index),
    average-purchases-per-user: (if (> (var-get total-users) u0) 
                                 (/ (var-get total-purchases) (var-get total-users)) 
                                 u0)
  }
)

;; Predict consumption likelihood based on advocacy intensity
(define-read-only (predict-consumption-likelihood (advocacy-intensity uint) (current-collection-size uint))
  (let
    (
      (advocacy-factor (* advocacy-intensity u5))
      (collection-factor (* current-collection-size u3))
      (base-likelihood u25)
    )
    (if (< (+ base-likelihood advocacy-factor collection-factor) u95)
      (+ base-likelihood advocacy-factor collection-factor)
      u95)
  )
)

;; Get justification pattern description
(define-read-only (get-justification-pattern (pattern-id uint))
  (map-get? justification-patterns pattern-id)
)

;; Private functions

;; Calculate irony score for a specific purchase
(define-private (calculate-purchase-irony (category-id uint) (collection-size uint) (advocacy-intensity uint) (self-awareness uint))
  (let
    (
      (category-data (map-get? product-categories category-id))
      (base-irony (if (is-some category-data) (get base-irony-level (unwrap-panic category-data)) u50))
      (collection-multiplier (* collection-size ACCUMULATION-MULTIPLIER))
      (advocacy-bonus (if (>= advocacy-intensity u7) ADVOCACY-CONTRADICTION-BONUS u0))
      (awareness-reduction (/ self-awareness u2)) ;; Higher awareness slightly reduces irony
    )
    (if (> (- (+ base-irony collection-multiplier advocacy-bonus) awareness-reduction) u1)
      (- (+ base-irony collection-multiplier advocacy-bonus) awareness-reduction)
      u1)
  )
)

;; Calculate hypocrisy index based on advocacy vs consumption patterns
(define-private (calculate-hypocrisy-index (consumption-score uint) (advocacy-intensity uint) (last-purchase-block uint) (current-block uint))
  (let
    (
      (time-since-purchase (if (> last-purchase-block u0) (- current-block last-purchase-block) u9999))
      (temporal-bonus (if (<= time-since-purchase u144) u15 u0)) ;; Advocating within 24h of purchase
      (intensity-factor (* advocacy-intensity u3))
      (consumption-factor (/ consumption-score u2))
    )
    (+ temporal-bonus intensity-factor consumption-factor)
  )
)

;; Update category-specific statistics
(define-private (update-category-stats (category-id uint) (price-paid uint))
  (let
    (
      (current-stats (default-to 
        {total-purchases: u0, average-price: u0, total-revenue: u0, irony-coefficient: u0, most-common-justification: u0, accumulation-tendency: u0}
        (map-get? category-consumption-stats category-id)
      ))
      (total-category-purchases (get total-purchases current-stats))
      (total-revenue (get total-revenue current-stats))
      (current-avg (get average-price current-stats))
    )
    (map-set category-consumption-stats category-id
      (merge current-stats {
        total-purchases: (+ total-category-purchases u1),
        average-price: (if (> total-category-purchases u0)
                       (/ (+ (* current-avg total-category-purchases) price-paid) (+ total-category-purchases u1))
                       price-paid),
        total-revenue: (+ total-revenue price-paid)
      })
    )
  )
)

;; Detect consumption binge patterns
(define-private (detect-consumption-binge (user principal) (current-block uint) (purchase-amount uint))
  (let
    (
      (user-profile (map-get? user-consumption-profiles user))
    )
    (if (is-some user-profile)
      (let
        (
          (last-purchases (get total-purchases (unwrap-panic user-profile)))
        )
        ;; Simple binge detection: multiple purchases in short timeframe
        ;; More sophisticated logic could be added here
        (if (> last-purchases u2)
          (begin
            ;; Record binge if detected
            (map-set consumption-binges
              {user: user, binge-id: (var-get next-binge-id)}
              {
                start-block: (- current-block BINGE-PURCHASE-WINDOW),
                end-block: current-block,
                items-purchased: u3, ;; simplified
                total-spent: purchase-amount, ;; simplified
                trigger-event: "Rapid sequential purchases detected",
                post-binge-regret-level: u0 ;; to be updated later
              }
            )
            (var-set next-binge-id (+ (var-get next-binge-id) u1))
          )
          false
        )
      )
      false
    )
  )
)

