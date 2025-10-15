;; WaterSave - Water Conservation Tokens
;; Rewards citizens for low water usage to promote conservation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-period (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-invalid-usage (err u107))

;; Token constants
(define-constant token-name "WaterSave Conservation Token")
(define-constant token-symbol "WSAVE")
(define-constant token-decimals u6)
(define-constant base-reward u1000000) ;; 1 WSAVE token (with 6 decimals)

;; Data structures
(define-map users
  { user: principal }
  {
    total-balance: uint,
    current-period-usage: uint,
    last-report-period: uint,
    total-rewards-earned: uint,
    conservation-level: (string-ascii 20),
    is-active: bool
  }
)

(define-map water-usage-reports
  { user: principal, period: uint }
  {
    gallons-used: uint,
    report-timestamp: uint,
    verified: bool,
    reward-amount: uint,
    conservation-tier: (string-ascii 20)
  }
)

(define-map conservation-tiers
  { tier: (string-ascii 20) }
  {
    min-usage: uint,
    max-usage: uint,
    reward-multiplier: uint,
    tier-name: (string-ascii 50)
  }
)

(define-map utility-partners
  { utility: principal }
  {
    name: (string-ascii 100),
    jurisdiction: (string-ascii 100),
    verified: bool,
    total-users: uint
  }
)

;; Data variables
(define-data-var total-supply uint u0)
(define-data-var current-period uint u1)
(define-data-var total-users uint u0)
(define-data-var total-rewards-distributed uint u0)

;; Initialize conservation tiers
(map-set conservation-tiers { tier: "PLATINUM" }
  {
    min-usage: u0,
    max-usage: u3000, ;; 0-3000 gallons per month
    reward-multiplier: u300,
    tier-name: "Platinum Conservationist"
  }
)

(map-set conservation-tiers { tier: "GOLD" }
  {
    min-usage: u3001,
    max-usage: u5000, ;; 3001-5000 gallons per month
    reward-multiplier: u200,
    tier-name: "Gold Conservationist"
  }
)

(map-set conservation-tiers { tier: "SILVER" }
  {
    min-usage: u5001,
    max-usage: u7000, ;; 5001-7000 gallons per month
    reward-multiplier: u150,
    tier-name: "Silver Conservationist"
  }
)

(map-set conservation-tiers { tier: "BRONZE" }
  {
    min-usage: u7001,
    max-usage: u10000, ;; 7001-10000 gallons per month
    reward-multiplier: u100,
    tier-name: "Bronze Conservationist"
  }
)

;; Register user in the water conservation program
(define-public (register-user)
  (let ((user tx-sender))
    (if (is-none (map-get? users { user: user }))
      (begin
        (map-set users { user: user }
          {
            total-balance: u0,
            current-period-usage: u0,
            last-report-period: u0,
            total-rewards-earned: u0,
            conservation-level: "NONE",
            is-active: true
          }
        )
        (var-set total-users (+ (var-get total-users) u1))
        (ok "User registered successfully")
      )
      (err err-already-exists)
    )
  )
)

;; Report water usage for a period
(define-public (report-water-usage (usage-gallons uint) (reporting-period uint))
  (let (
    (user tx-sender)
    (user-data (unwrap! (map-get? users { user: user }) err-not-found))
  )
    (asserts! (> usage-gallons u0) err-invalid-usage)
    (asserts! (>= reporting-period (var-get current-period)) err-invalid-period)
    
    ;; Check if already reported for this period
    (asserts! (is-none (map-get? water-usage-reports { user: user, period: reporting-period })) err-already-exists)
    
    (let (
      (conservation-tier (calculate-conservation-tier usage-gallons))
      (tier-data (unwrap! (map-get? conservation-tiers { tier: conservation-tier }) err-not-found))
      (reward-amount (calculate-reward usage-gallons (get reward-multiplier tier-data)))
    )
      ;; Record the usage report
      (map-set water-usage-reports { user: user, period: reporting-period }
        {
          gallons-used: usage-gallons,
          report-timestamp: stacks-block-height,
          verified: false,
          reward-amount: reward-amount,
          conservation-tier: conservation-tier
        }
      )
      
      ;; Update user data
      (map-set users { user: user }
        (merge user-data {
          current-period-usage: usage-gallons,
          last-report-period: reporting-period,
          conservation-level: conservation-tier
        })
      )
      
      (ok { period: reporting-period, usage: usage-gallons, tier: conservation-tier, reward: reward-amount })
    )
  )
)

;; Verify usage report by utility partner and distribute rewards
(define-public (verify-and-reward (user principal) (reporting-period uint))
  (let (
    (report-key { user: user, period: reporting-period })
    (report-data (unwrap! (map-get? water-usage-reports report-key) err-not-found))
    (user-data (unwrap! (map-get? users { user: user }) err-not-found))
    (utility (unwrap! (map-get? utility-partners { utility: tx-sender }) err-unauthorized))
  )
    (asserts! (get verified utility) err-unauthorized)
    (asserts! (not (get verified report-data)) err-already-exists)
    
    (let (
      (reward-amount (get reward-amount report-data))
      (new-balance (+ (get total-balance user-data) reward-amount))
      (new-total-rewards (+ (get total-rewards-earned user-data) reward-amount))
    )
      ;; Mark report as verified
      (map-set water-usage-reports report-key
        (merge report-data { verified: true })
      )
      
      ;; Update user balance and rewards
      (map-set users { user: user }
        (merge user-data {
          total-balance: new-balance,
          total-rewards-earned: new-total-rewards
        })
      )
      
      ;; Update global stats
      (var-set total-supply (+ (var-get total-supply) reward-amount))
      (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
      
      (ok { user: user, reward: reward-amount, new-balance: new-balance })
    )
  )
)

;; Register utility partner
(define-public (register-utility (utility principal) (name (string-ascii 100)) (jurisdiction (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set utility-partners { utility: utility }
      {
        name: name,
        jurisdiction: jurisdiction,
        verified: true,
        total-users: u0
      }
    )
    (ok "Utility partner registered")
  )
)

;; Transfer tokens between users
(define-public (transfer (recipient principal) (amount uint))
  (let (
    (sender tx-sender)
    (sender-data (unwrap! (map-get? users { user: sender }) err-not-found))
    (recipient-data (unwrap! (map-get? users { user: recipient }) err-not-found))
  )
    (asserts! (<= amount (get total-balance sender-data)) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Update sender balance
    (map-set users { user: sender }
      (merge sender-data {
        total-balance: (- (get total-balance sender-data) amount)
      })
    )
    
    ;; Update recipient balance
    (map-set users { user: recipient }
      (merge recipient-data {
        total-balance: (+ (get total-balance recipient-data) amount)
      })
    )
    
    (ok { from: sender, to: recipient, amount: amount })
  )
)

;; Helper function to calculate conservation tier based on usage
(define-private (calculate-conservation-tier (usage uint))
  (if (<= usage u3000)
    "PLATINUM"
    (if (<= usage u5000)
      "GOLD"
      (if (<= usage u7000)
        "SILVER"
        (if (<= usage u10000)
          "BRONZE"
          "STANDARD"
        )
      )
    )
  )
)

;; Helper function to calculate reward based on usage and multiplier
(define-private (calculate-reward (usage uint) (multiplier uint))
  (if (<= usage u10000)
    (/ (* base-reward multiplier) u100)
    u0
  )
)

;; Advance to next reporting period (admin only)
(define-public (advance-period)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set current-period (+ (var-get current-period) u1))
    (ok (var-get current-period))
  )
)

;; Read-only functions

;; Get user information
(define-read-only (get-user-info (user principal))
  (map-get? users { user: user })
)

;; Get usage report
(define-read-only (get-usage-report (user principal) (period uint))
  (map-get? water-usage-reports { user: user, period: period })
)

;; Get conservation tier info
(define-read-only (get-conservation-tier (tier (string-ascii 20)))
  (map-get? conservation-tiers { tier: tier })
)

;; Get utility partner info
(define-read-only (get-utility-info (utility principal))
  (map-get? utility-partners { utility: utility })
)

;; Get token info
(define-read-only (get-token-info)
  {
    name: token-name,
    symbol: token-symbol,
    decimals: token-decimals,
    total-supply: (var-get total-supply)
  }
)

;; Get program stats
(define-read-only (get-program-stats)
  {
    current-period: (var-get current-period),
    total-users: (var-get total-users),
    total-rewards-distributed: (var-get total-rewards-distributed),
    total-supply: (var-get total-supply)
  }
)

;; Get user balance
(define-read-only (get-balance (user principal))
  (match (map-get? users { user: user })
    user-data (ok (get total-balance user-data))
    err-not-found
  )
)