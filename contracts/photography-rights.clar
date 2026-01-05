;; SnapDAO Photography Rights Management Contract
;; Manages NFT-based photography licensing and rights transfers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-not-found (err u102))
(define-constant err-invalid-license-type (err u103))
(define-constant err-license-expired (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-license-not-found (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-proposal-not-found (err u108))
(define-constant err-voting-ended (err u109))
(define-constant err-already-voted (err u110))
(define-constant err-invalid-amount (err u111))
(define-constant err-transfer-failed (err u112))

;; License type constants
(define-constant license-commercial u1)
(define-constant license-editorial u2)
(define-constant license-personal u3)

;; Default royalty percentage (10%)
(define-constant default-royalty-percent u10)

;; Data Variables
(define-data-var token-id-nonce uint u0)
(define-data-var license-id-nonce uint u0)
(define-data-var proposal-id-nonce uint u0)
(define-data-var platform-fee-percent uint u5)

;; Data Maps

;; NFT Storage
(define-map photo-nfts
  uint
  {
    photographer: principal,
    owner: principal,
    image-uri: (string-ascii 256),
    minted-at: uint,
    total-revenue: uint
  }
)

;; License Storage
(define-map licenses
  uint
  {
    token-id: uint,
    licensee: principal,
    license-type: uint,
    granted-at: uint,
    expires-at: uint,
    is-active: bool,
    price-paid: uint
  }
)

;; License Pricing per NFT and Type
(define-map license-prices
  { token-id: uint, license-type: uint }
  uint
)

;; Photographer Earnings
(define-map photographer-earnings
  principal
  uint
)

;; Token ID to License IDs mapping
(define-map token-licenses
  { token-id: uint, licensee: principal }
  uint
)

;; DAO Proposals
(define-map proposals
  uint
  {
    creator: principal,
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    voting-ends-at: uint,
    executed: bool
  }
)

;; Voting Records
(define-map votes
  { proposal-id: uint, voter: principal }
  bool
)

;; Royalty Settings per Token
(define-map royalty-settings
  uint
  uint
)

;; Read-only functions

(define-read-only (get-nft-owner (token-id uint))
  (ok (get owner (map-get? photo-nfts token-id)))
)

(define-read-only (get-nft-metadata (token-id uint))
  (ok (map-get? photo-nfts token-id))
)

(define-read-only (get-license-info (license-id uint))
  (ok (map-get? licenses license-id))
)

(define-read-only (get-license-price (token-id uint) (license-type uint))
  (ok (map-get? license-prices { token-id: token-id, license-type: license-type }))
)

(define-read-only (get-photographer-earnings (photographer principal))
  (ok (default-to u0 (map-get? photographer-earnings photographer)))
)

(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (verify-license (license-id uint) (current-height uint))
  (let
    (
      (license-data (unwrap! (map-get? licenses license-id) err-license-not-found))
    )
    (ok {
      is-valid: (and 
        (get is-active license-data)
        (>= (get expires-at license-data) current-height)
      ),
      license-type: (get license-type license-data),
      expires-at: (get expires-at license-data)
    })
  )
)

(define-read-only (calculate-royalty (sale-price uint) (token-id uint))
  (let
    (
      (royalty-percent (default-to default-royalty-percent (map-get? royalty-settings token-id)))
    )
    (ok (/ (* sale-price royalty-percent) u100))
  )
)

(define-read-only (get-current-token-id)
  (ok (var-get token-id-nonce))
)

(define-read-only (get-current-license-id)
  (ok (var-get license-id-nonce))
)

(define-read-only (get-current-proposal-id)
  (ok (var-get proposal-id-nonce))
)

;; Public functions

;; Mint new photography NFT
(define-public (mint-photo-nft (image-uri (string-ascii 256)))
  (let
    (
      (new-token-id (+ (var-get token-id-nonce) u1))
    )
    (map-set photo-nfts new-token-id {
      photographer: tx-sender,
      owner: tx-sender,
      image-uri: image-uri,
      minted-at: stacks-block-height,
      total-revenue: u0
    })
    (map-set royalty-settings new-token-id default-royalty-percent)
    (var-set token-id-nonce new-token-id)
    (ok new-token-id)
  )
)

;; Transfer NFT ownership
(define-public (transfer-photo-nft (token-id uint) (recipient principal) (sale-price uint))
  (let
    (
      (nft-data (unwrap! (map-get? photo-nfts token-id) err-token-not-found))
      (current-owner (get owner nft-data))
      (photographer (get photographer nft-data))
      (royalty-amount (unwrap! (calculate-royalty sale-price token-id) err-invalid-amount))
      (owner-payment (- sale-price royalty-amount))
    )
    (asserts! (is-eq tx-sender current-owner) err-not-token-owner)
    (asserts! (> sale-price u0) err-invalid-amount)
    
    ;; Transfer payment from recipient to current owner
    (unwrap! (stx-transfer? owner-payment recipient current-owner) err-transfer-failed)
    
    ;; Transfer royalty to photographer if not the current owner
    (if (not (is-eq current-owner photographer))
      (begin
        (unwrap! (stx-transfer? royalty-amount recipient photographer) err-transfer-failed)
        (map-set photographer-earnings photographer 
          (+ (default-to u0 (map-get? photographer-earnings photographer)) royalty-amount)
        )
      )
      true
    )
    
    ;; Update NFT owner
    (map-set photo-nfts token-id (merge nft-data { 
      owner: recipient,
      total-revenue: (+ (get total-revenue nft-data) sale-price)
    }))
    
    (ok true)
  )
)

;; Set license pricing
(define-public (set-license-price (token-id uint) (license-type uint) (price uint))
  (let
    (
      (nft-data (unwrap! (map-get? photo-nfts token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender (get owner nft-data)) err-not-token-owner)
    (asserts! (or (is-eq license-type license-commercial) 
                  (or (is-eq license-type license-editorial) 
                      (is-eq license-type license-personal))) 
              err-invalid-license-type)
    
    (map-set license-prices { token-id: token-id, license-type: license-type } price)
    (ok true)
  )
)

;; Purchase a license
(define-public (purchase-license (token-id uint) (license-type uint) (duration-blocks uint))
  (let
    (
      (nft-data (unwrap! (map-get? photo-nfts token-id) err-token-not-found))
      (owner (get owner nft-data))
      (photographer (get photographer nft-data))
      (price (unwrap! (map-get? license-prices { token-id: token-id, license-type: license-type }) 
                      err-invalid-license-type))
      (new-license-id (+ (var-get license-id-nonce) u1))
      (expires-at (+ stacks-block-height duration-blocks))
    )
    (asserts! (> price u0) err-insufficient-payment)
    (asserts! (> duration-blocks u0) err-invalid-amount)
    
    ;; Transfer payment to NFT owner
    (unwrap! (stx-transfer? price tx-sender owner) err-transfer-failed)
    
    ;; Create license record
    (map-set licenses new-license-id {
      token-id: token-id,
      licensee: tx-sender,
      license-type: license-type,
      granted-at: stacks-block-height,
      expires-at: expires-at,
      is-active: true,
      price-paid: price
    })
    
    ;; Map token and licensee to license ID
    (map-set token-licenses { token-id: token-id, licensee: tx-sender } new-license-id)
    
    ;; Update earnings
    (map-set photographer-earnings photographer
      (+ (default-to u0 (map-get? photographer-earnings photographer)) price)
    )
    
    ;; Update NFT revenue
    (map-set photo-nfts token-id (merge nft-data {
      total-revenue: (+ (get total-revenue nft-data) price)
    }))
    
    (var-set license-id-nonce new-license-id)
    (ok new-license-id)
  )
)

;; Revoke a license (owner only)
(define-public (revoke-license (license-id uint))
  (let
    (
      (license-data (unwrap! (map-get? licenses license-id) err-license-not-found))
      (token-id (get token-id license-data))
      (nft-data (unwrap! (map-get? photo-nfts token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender (get owner nft-data)) err-not-token-owner)
    
    (map-set licenses license-id (merge license-data { is-active: false }))
    (ok true)
  )
)

;; Withdraw photographer earnings
(define-public (withdraw-earnings)
  (let
    (
      (earnings (default-to u0 (map-get? photographer-earnings tx-sender)))
    )
    (asserts! (> earnings u0) err-invalid-amount)
    
    ;; Reset earnings to zero
    (map-set photographer-earnings tx-sender u0)
    
    ;; Transfer earnings to photographer
    (unwrap! (as-contract (stx-transfer? earnings tx-sender tx-sender)) err-transfer-failed)
    (ok earnings)
  )
)

;; Create DAO proposal
(define-public (create-proposal (description (string-ascii 500)) (voting-duration uint))
  (let
    (
      (new-proposal-id (+ (var-get proposal-id-nonce) u1))
      (voting-ends-at (+ stacks-block-height voting-duration))
    )
    (map-set proposals new-proposal-id {
      creator: tx-sender,
      description: description,
      votes-for: u0,
      votes-against: u0,
      created-at: stacks-block-height,
      voting-ends-at: voting-ends-at,
      executed: false
    })
    
    (var-set proposal-id-nonce new-proposal-id)
    (ok new-proposal-id)
  )
)

;; Vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (already-voted (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (is-none already-voted) err-already-voted)
    (asserts! (< stacks-block-height (get voting-ends-at proposal-data)) err-voting-ended)
    
    ;; Record vote
    (map-set votes { proposal-id: proposal-id, voter: tx-sender } vote-for)
    
    ;; Update vote count
    (if vote-for
      (map-set proposals proposal-id (merge proposal-data {
        votes-for: (+ (get votes-for proposal-data) u1)
      }))
      (map-set proposals proposal-id (merge proposal-data {
        votes-against: (+ (get votes-against proposal-data) u1)
      }))
    )
    
    (ok true)
  )
)

;; Execute proposal (contract owner only for now)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= stacks-block-height (get voting-ends-at proposal-data)) err-voting-ended)
    (asserts! (not (get executed proposal-data)) err-unauthorized)
    (asserts! (> (get votes-for proposal-data) (get votes-against proposal-data)) err-unauthorized)
    
    ;; Mark as executed
    (map-set proposals proposal-id (merge proposal-data { executed: true }))
    (ok true)
  )
)

;; Set royalty percentage for a token
(define-public (set-royalty-percent (token-id uint) (percent uint))
  (let
    (
      (nft-data (unwrap! (map-get? photo-nfts token-id) err-token-not-found))
    )
    (asserts! (is-eq tx-sender (get photographer nft-data)) err-unauthorized)
    (asserts! (<= percent u100) err-invalid-amount)
    
    (map-set royalty-settings token-id percent)
    (ok true)
  )
)

;; Batch mint multiple NFTs
(define-public (batch-mint-nfts (image-uris (list 10 (string-ascii 256))))
  (ok (map mint-single-nft image-uris))
)

;; Helper for batch minting
(define-private (mint-single-nft (image-uri (string-ascii 256)))
  (let
    (
      (new-token-id (+ (var-get token-id-nonce) u1))
    )
    (map-set photo-nfts new-token-id {
      photographer: tx-sender,
      owner: tx-sender,
      image-uri: image-uri,
      minted-at: stacks-block-height,
      total-revenue: u0
    })
    (map-set royalty-settings new-token-id default-royalty-percent)
    (var-set token-id-nonce new-token-id)
    new-token-id
  )
)

;; Get all active licenses for a licensee
(define-read-only (get-licensee-license (token-id uint) (licensee principal))
  (ok (map-get? token-licenses { token-id: token-id, licensee: licensee }))
)

;; Check if address owns any NFTs
(define-read-only (is-photographer (address principal))
  (ok (> (default-to u0 (map-get? photographer-earnings address)) u0))
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percent))
)

;; Set platform fee (contract owner only)
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-amount)
    (var-set platform-fee-percent new-fee)
    (ok true)
  )
)

;; title: photography-rights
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

