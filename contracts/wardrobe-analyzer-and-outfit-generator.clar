;; Wardrobe Analyzer and Outfit Generator
;; Catalogs clothing items, analyzes style preferences, and generates personalized outfit recommendations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-limit-exceeded (err u105))

;; Data Variables
(define-data-var next-item-id uint u1)
(define-data-var next-outfit-id uint u1)
(define-data-var next-profile-id uint u1)

;; Data Maps

;; Wardrobe Items Storage
(define-map wardrobe-items
  { item-id: uint }
  {
    owner: principal,
    item-name: (string-ascii 100),
    item-type: (string-ascii 50),
    color: (string-ascii 50),
    style-category: (string-ascii 50),
    season: (string-ascii 20),
    usage-count: uint,
    last-worn: uint,
    is-active: bool
  }
)

;; User Style Profiles
(define-map style-profiles
  { profile-id: uint }
  {
    owner: principal,
    body-type: (string-ascii 50),
    preferred-style: (string-ascii 50),
    color-preference: (string-ascii 50),
    comfort-priority: uint,
    created-at: uint
  }
)

;; Generated Outfits
(define-map outfits
  { outfit-id: uint }
  {
    owner: principal,
    occasion: (string-ascii 50),
    top-item-id: uint,
    bottom-item-id: uint,
    shoes-item-id: uint,
    rating: uint,
    times-worn: uint,
    created-at: uint,
    weather-suitable: bool
  }
)

;; User Wardrobe Index
(define-map user-wardrobe-index
  { owner: principal }
  {
    total-items: uint,
    active-items: uint,
    last-updated: uint
  }
)

;; Occasion Preferences
(define-map occasion-preferences
  { owner: principal, occasion: (string-ascii 50) }
  {
    preferred-style: (string-ascii 50),
    formality-level: uint,
    color-scheme: (string-ascii 50)
  }
)

;; Read-Only Functions

(define-read-only (get-wardrobe-item (item-id uint))
  (map-get? wardrobe-items { item-id: item-id })
)

(define-read-only (get-style-profile (profile-id uint))
  (map-get? style-profiles { profile-id: profile-id })
)

(define-read-only (get-outfit (outfit-id uint))
  (map-get? outfits { outfit-id: outfit-id })
)

(define-read-only (get-user-wardrobe-stats (user principal))
  (map-get? user-wardrobe-index { owner: user })
)

(define-read-only (get-occasion-preference (user principal) (occasion (string-ascii 50)))
  (map-get? occasion-preferences { owner: user, occasion: occasion })
)

(define-read-only (get-next-item-id)
  (ok (var-get next-item-id))
)

(define-read-only (get-next-outfit-id)
  (ok (var-get next-outfit-id))
)

;; Public Functions

;; Add a new wardrobe item
(define-public (add-wardrobe-item
  (item-name (string-ascii 100))
  (item-type (string-ascii 50))
  (color (string-ascii 50))
  (style-category (string-ascii 50))
  (season (string-ascii 20)))
  (let
    (
      (item-id (var-get next-item-id))
      (current-stats (default-to
        { total-items: u0, active-items: u0, last-updated: u0 }
        (map-get? user-wardrobe-index { owner: tx-sender })))
    )
    (asserts! (> (len item-name) u0) err-invalid-input)
    (asserts! (> (len item-type) u0) err-invalid-input)
    
    (map-set wardrobe-items
      { item-id: item-id }
      {
        owner: tx-sender,
        item-name: item-name,
        item-type: item-type,
        color: color,
        style-category: style-category,
        season: season,
        usage-count: u0,
        last-worn: u0,
        is-active: true
      }
    )
    
    (map-set user-wardrobe-index
      { owner: tx-sender }
      {
        total-items: (+ (get total-items current-stats) u1),
        active-items: (+ (get active-items current-stats) u1),
        last-updated: stacks-block-height
      }
    )
    
    (var-set next-item-id (+ item-id u1))
    (ok item-id)
  )
)

;; Update wardrobe item usage
(define-public (update-item-usage (item-id uint))
  (let
    (
      (item (unwrap! (map-get? wardrobe-items { item-id: item-id }) err-not-found))
    )
    (asserts! (is-eq (get owner item) tx-sender) err-unauthorized)
    (asserts! (get is-active item) err-invalid-input)
    
    (map-set wardrobe-items
      { item-id: item-id }
      (merge item {
        usage-count: (+ (get usage-count item) u1),
        last-worn: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Deactivate wardrobe item
(define-public (deactivate-item (item-id uint))
  (let
    (
      (item (unwrap! (map-get? wardrobe-items { item-id: item-id }) err-not-found))
      (current-stats (unwrap! (map-get? user-wardrobe-index { owner: tx-sender }) err-not-found))
    )
    (asserts! (is-eq (get owner item) tx-sender) err-unauthorized)
    (asserts! (get is-active item) err-invalid-input)
    
    (map-set wardrobe-items
      { item-id: item-id }
      (merge item { is-active: false })
    )
    
    (map-set user-wardrobe-index
      { owner: tx-sender }
      (merge current-stats {
        active-items: (- (get active-items current-stats) u1),
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Create style profile
(define-public (create-style-profile
  (body-type (string-ascii 50))
  (preferred-style (string-ascii 50))
  (color-preference (string-ascii 50))
  (comfort-priority uint))
  (let
    (
      (profile-id (var-get next-profile-id))
    )
    (asserts! (> (len body-type) u0) err-invalid-input)
    (asserts! (<= comfort-priority u10) err-invalid-input)
    
    (map-set style-profiles
      { profile-id: profile-id }
      {
        owner: tx-sender,
        body-type: body-type,
        preferred-style: preferred-style,
        color-preference: color-preference,
        comfort-priority: comfort-priority,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-profile-id (+ profile-id u1))
    (ok profile-id)
  )
)

;; Generate outfit recommendation
(define-public (generate-outfit
  (occasion (string-ascii 50))
  (style-preference (string-ascii 50))
  (weather-suitable bool)
  (top-item-id uint)
  (bottom-item-id uint)
  (shoes-item-id uint))
  (let
    (
      (outfit-id (var-get next-outfit-id))
      (top-item (unwrap! (map-get? wardrobe-items { item-id: top-item-id }) err-not-found))
      (bottom-item (unwrap! (map-get? wardrobe-items { item-id: bottom-item-id }) err-not-found))
      (shoes-item (unwrap! (map-get? wardrobe-items { item-id: shoes-item-id }) err-not-found))
    )
    (asserts! (is-eq (get owner top-item) tx-sender) err-unauthorized)
    (asserts! (is-eq (get owner bottom-item) tx-sender) err-unauthorized)
    (asserts! (is-eq (get owner shoes-item) tx-sender) err-unauthorized)
    (asserts! (get is-active top-item) err-invalid-input)
    (asserts! (get is-active bottom-item) err-invalid-input)
    (asserts! (get is-active shoes-item) err-invalid-input)
    
    (map-set outfits
      { outfit-id: outfit-id }
      {
        owner: tx-sender,
        occasion: occasion,
        top-item-id: top-item-id,
        bottom-item-id: bottom-item-id,
        shoes-item-id: shoes-item-id,
        rating: u0,
        times-worn: u0,
        created-at: stacks-block-height,
        weather-suitable: weather-suitable
      }
    )
    
    (var-set next-outfit-id (+ outfit-id u1))
    (ok outfit-id)
  )
)

;; Rate an outfit
(define-public (rate-outfit (outfit-id uint) (rating uint))
  (let
    (
      (outfit (unwrap! (map-get? outfits { outfit-id: outfit-id }) err-not-found))
    )
    (asserts! (is-eq (get owner outfit) tx-sender) err-unauthorized)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-input)
    
    (map-set outfits
      { outfit-id: outfit-id }
      (merge outfit { rating: rating })
    )
    (ok true)
  )
)

;; Record outfit worn
(define-public (record-outfit-worn (outfit-id uint))
  (let
    (
      (outfit (unwrap! (map-get? outfits { outfit-id: outfit-id }) err-not-found))
    )
    (asserts! (is-eq (get owner outfit) tx-sender) err-unauthorized)
    
    ;; Update outfit worn count
    (map-set outfits
      { outfit-id: outfit-id }
      (merge outfit {
        times-worn: (+ (get times-worn outfit) u1)
      })
    )
    
    ;; Update individual item usage
    (try! (update-item-usage (get top-item-id outfit)))
    (try! (update-item-usage (get bottom-item-id outfit)))
    (try! (update-item-usage (get shoes-item-id outfit)))
    
    (ok true)
  )
)

;; Set occasion preference
(define-public (set-occasion-preference
  (occasion (string-ascii 50))
  (preferred-style (string-ascii 50))
  (formality-level uint)
  (color-scheme (string-ascii 50)))
  (begin
    (asserts! (> (len occasion) u0) err-invalid-input)
    (asserts! (<= formality-level u10) err-invalid-input)
    
    (map-set occasion-preferences
      { owner: tx-sender, occasion: occasion }
      {
        preferred-style: preferred-style,
        formality-level: formality-level,
        color-scheme: color-scheme
      }
    )
    (ok true)
  )
)


;; title: wardrobe-analyzer-and-outfit-generator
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

