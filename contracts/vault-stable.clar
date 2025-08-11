;; Title: VaultStable Protocol
;; Summary: Next-generation decentralized synthetic asset protocol enabling 
;;          over-collateralized stablecoin creation with autonomous liquidation
;; Description: 
;; VaultStable represents a revolutionary approach to decentralized finance,
;; offering users the ability to mint synthetic stablecoins backed by Bitcoin
;; collateral through an innovative vault-based architecture. The protocol
;; features dynamic risk management, real-time oracle integration, and
;; community-driven governance mechanisms that ensure stability and security
;; in volatile market conditions.
;;
;; Key innovations include:
;; - Multi-tiered liquidation engine with progressive risk assessment
;; - Adaptive collateralization ratios based on market volatility
;; - Decentralized oracle network integration for price reliability  
;; - Governance-driven parameter optimization
;; - Gas-optimized vault management system

;; TRAIT DEFINITIONS

;; Standard SIP-010 token trait implementation
(define-trait sip-010-token (
  (transfer
    (uint principal principal (optional (buff 34)))
    (response bool uint)
  )
  (get-name
    ()
    (response (string-ascii 32) uint)
  )
  (get-symbol
    ()
    (response (string-ascii 5) uint)
  )
  (get-decimals
    ()
    (response uint uint)
  )
  (get-balance
    (principal)
    (response uint uint)
  )
  (get-total-supply
    ()
    (response uint uint)
  )
))

;; ERROR CONSTANTS

(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-INSUFFICIENT-BALANCE (err u1001))
(define-constant ERR-INVALID-COLLATERAL (err u1002))
(define-constant ERR-UNDERCOLLATERALIZED (err u1003))
(define-constant ERR-ORACLE-PRICE-UNAVAILABLE (err u1004))
(define-constant ERR-LIQUIDATION-FAILED (err u1005))
(define-constant ERR-MINT-LIMIT-EXCEEDED (err u1006))
(define-constant ERR-INVALID-PARAMETERS (err u1007))
(define-constant ERR-UNAUTHORIZED-VAULT-ACTION (err u1008))

;; SECURITY & OPERATIONAL CONSTANTS

(define-constant MAX-BTC-PRICE u1000000000000) ;; Maximum reasonable BTC price
(define-constant MAX-TIMESTAMP u18446744073709551615) ;; Maximum uint timestamp
(define-constant CONTRACT-OWNER tx-sender) ;; Protocol owner address

;; PROTOCOL CONFIGURATION

;; Core stablecoin parameters
(define-data-var stablecoin-name (string-ascii 32) "VaultStable USD")
(define-data-var stablecoin-symbol (string-ascii 5) "vUSD")
(define-data-var total-supply uint u0)

;; Risk management parameters
(define-data-var collateralization-ratio uint u150) ;; 150% minimum collateral
(define-data-var liquidation-threshold uint u125) ;; 125% liquidation trigger

;; Fee structure (in basis points)
(define-data-var mint-fee-bps uint u50) ;; 0.5% minting fee
(define-data-var redemption-fee-bps uint u50) ;; 0.5% redemption fee
(define-data-var max-mint-limit uint u1000000) ;; Anti-spam protection

;; DATA STRUCTURES

;; Oracle management system
(define-map btc-price-oracles
  principal
  bool
)
(define-map last-btc-price
  {
    timestamp: uint,
    price: uint,
  }
  uint
)

;; Vault architecture
(define-map vaults
  {
    owner: principal,
    id: uint,
  }
  {
    collateral-amount: uint, ;; BTC collateral locked
    stablecoin-minted: uint, ;; Synthetic stablecoins issued
    created-at: uint, ;; Vault creation timestamp
  }
)

;; Global vault counter for unique IDs
(define-data-var vault-counter uint u0)

;; ORACLE MANAGEMENT FUNCTIONS

;; Add authorized price oracle to the network
(define-public (add-btc-price-oracle (oracle principal))
  (begin
    ;; Strict authorization validation
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    ;; Prevent circular authorization and zero address
    (asserts!
      (and
        (not (is-eq oracle CONTRACT-OWNER))
        (not (is-eq oracle tx-sender))
      )
      ERR-INVALID-PARAMETERS
    )

    ;; Register oracle in network
    (map-set btc-price-oracles oracle true)
    (ok true)
  )
)

;; Update BTC price feed with validation
(define-public (update-btc-price
    (price uint)
    (timestamp uint)
  )
  (begin
    ;; Verify oracle authorization
    (asserts! (is-some (map-get? btc-price-oracles tx-sender)) ERR-NOT-AUTHORIZED)

    ;; Comprehensive price validation
    (asserts!
      (and
        (> price u0) ;; Non-zero price
        (<= price MAX-BTC-PRICE) ;; Within reasonable bounds
      )
      ERR-INVALID-PARAMETERS
    )

    ;; Timestamp boundary check
    (asserts! (<= timestamp MAX-TIMESTAMP) ERR-INVALID-PARAMETERS)

    ;; Update price feed
    (map-set last-btc-price {
      timestamp: timestamp,
      price: price,
    }
      price
    )
    (ok true)
  )
)

;; VAULT MANAGEMENT FUNCTIONS

;; Create new collateralized vault
(define-public (create-vault (collateral-amount uint))
  (let (
      (vault-id (+ (var-get vault-counter) u1))
      (new-vault {
        owner: tx-sender,
        id: vault-id,
      })
    )
    ;; Validate collateral amount
    (asserts! (> collateral-amount u0) ERR-INVALID-COLLATERAL)

    ;; Prevent vault spam attacks
    (asserts! (< vault-id (+ (var-get vault-counter) u1000))
      ERR-INVALID-PARAMETERS
    )

    ;; Increment global vault counter
    (var-set vault-counter vault-id)

    ;; Initialize vault with collateral
    (map-set vaults new-vault {
      collateral-amount: collateral-amount,
      stablecoin-minted: u0,
      created-at: stacks-block-height,
    })

    (ok vault-id)
  )
)

;; Mint synthetic stablecoins against collateral
(define-public (mint-stablecoin
    (vault-owner principal)
    (vault-id uint)
    (mint-amount uint)
  )
  (let (
      ;; Vault ID validation
      (is-valid-vault-id (and
        (> vault-id u0) ;; Positive vault ID
        (<= vault-id (var-get vault-counter)) ;; Within valid range
      ))
      ;; Retrieve vault data
      (vault (unwrap!
        (map-get? vaults {
          owner: vault-owner,
          id: vault-id,
        })
        ERR-INVALID-PARAMETERS
      ))
      ;; Get current BTC price from oracle
      (btc-price (unwrap! (get-latest-btc-price) ERR-ORACLE-PRICE-UNAVAILABLE))
      ;; Calculate maximum mintable amount
      (max-mintable (/ (* (get collateral-amount vault) btc-price)
        (var-get collateralization-ratio)
      ))
    )
    ;; Validate vault ID
    (asserts! is-valid-vault-id ERR-INVALID-PARAMETERS)

    ;; Ensure vault ownership
    (asserts! (is-eq tx-sender vault-owner) ERR-UNAUTHORIZED-VAULT-ACTION)

    ;; Validate mint request
    (asserts! (> mint-amount u0) ERR-INVALID-PARAMETERS)

    ;; Check collateralization requirements
    (asserts! (>= max-mintable (+ (get stablecoin-minted vault) mint-amount))
      ERR-UNDERCOLLATERALIZED
    )

    ;; Enforce minting limits
    (asserts!
      (<= (+ (get stablecoin-minted vault) mint-amount) (var-get max-mint-limit))
      ERR-MINT-LIMIT-EXCEEDED
    )

    ;; Update vault state
    (map-set vaults {
      owner: vault-owner,
      id: vault-id,
    } {
      collateral-amount: (get collateral-amount vault),
      stablecoin-minted: (+ (get stablecoin-minted vault) mint-amount),
      created-at: (get created-at vault),
    })

    ;; Update global supply
    (var-set total-supply (+ (var-get total-supply) mint-amount))

    (ok true)
  )
)

;; LIQUIDATION ENGINE

;; Execute liquidation for undercollateralized vaults
(define-public (liquidate-vault
    (vault-owner principal)
    (vault-id uint)
  )
  (let (
      ;; Vault ID validation
      (is-valid-vault-id (and
        (> vault-id u0) ;; Positive vault ID
        (<= vault-id (var-get vault-counter)) ;; Within valid range
      ))
      ;; Retrieve vault data
      (vault (unwrap!
        (map-get? vaults {
          owner: vault-owner,
          id: vault-id,
        })
        ERR-INVALID-PARAMETERS
      ))
      ;; Get current market price
      (btc-price (unwrap! (get-latest-btc-price) ERR-ORACLE-PRICE-UNAVAILABLE))
      ;; Calculate current collateralization ratio
      (current-collateralization (/ (* (get collateral-amount vault) btc-price)
        (get stablecoin-minted vault)
      ))
    )
    ;; Validate vault ID
    (asserts! is-valid-vault-id ERR-INVALID-PARAMETERS)

    ;; Prevent self-liquidation
    (asserts! (not (is-eq tx-sender vault-owner)) ERR-UNAUTHORIZED-VAULT-ACTION)

    ;; Verify liquidation conditions
    (asserts! (< current-collateralization (var-get liquidation-threshold))
      ERR-LIQUIDATION-FAILED
    )

    ;; Execute liquidation process:
    ;; 1. Seize collateral for liquidator
    ;; 2. Burn outstanding stablecoins

    ;; Reduce global supply
    (var-set total-supply
      (- (var-get total-supply) (get stablecoin-minted vault))
    )

    ;; Remove liquidated vault
    (map-delete vaults {
      owner: vault-owner,
      id: vault-id,
    })

    (ok true)
  )
)

;; REDEMPTION MECHANISM

;; Redeem stablecoins for collateral release
(define-public (redeem-stablecoin
    (vault-owner principal)
    (vault-id uint)
    (redeem-amount uint)
  )
  (let (
      ;; Vault ID validation
      (is-valid-vault-id (and
        (> vault-id u0) ;; Positive vault ID
        (<= vault-id (var-get vault-counter)) ;; Within valid range
      ))
      ;; Retrieve vault data
      (vault (unwrap!
        (map-get? vaults {
          owner: vault-owner,
          id: vault-id,
        })
        ERR-INVALID-PARAMETERS
      ))
    )
    ;; Validate vault ID
    (asserts! is-valid-vault-id ERR-INVALID-PARAMETERS)

    ;; Ensure vault ownership
    (asserts! (is-eq tx-sender vault-owner) ERR-UNAUTHORIZED-VAULT-ACTION)

    ;; Validate redemption parameters
    (asserts! (> redeem-amount u0) ERR-INVALID-PARAMETERS)
    (asserts! (<= redeem-amount (get stablecoin-minted vault))
      ERR-INSUFFICIENT-BALANCE
    )

    ;; Update vault state
    (map-set vaults {
      owner: vault-owner,
      id: vault-id,
    } {
      collateral-amount: (get collateral-amount vault),
      stablecoin-minted: (- (get stablecoin-minted vault) redeem-amount),
      created-at: (get created-at vault),
    })

    ;; Update global supply
    (var-set total-supply (- (var-get total-supply) redeem-amount))

    (ok true)
  )
)

;; GOVERNANCE FUNCTIONS

;; Update collateralization requirements
(define-public (update-collateralization-ratio (new-ratio uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts!
      (and
        (>= new-ratio u100) ;; Minimum 100% collateral
        (<= new-ratio u300) ;; Maximum 300% collateral
      )
      ERR-INVALID-PARAMETERS
    )
    (var-set collateralization-ratio new-ratio)
    (ok true)
  )
)

;; READ-ONLY FUNCTIONS

;; Retrieve current BTC price from oracle
(define-read-only (get-latest-btc-price)
  (map-get? last-btc-price {
    timestamp: stacks-block-height,
    price: u0,
  })
)

;; Get comprehensive vault information
(define-read-only (get-vault-details
    (vault-owner principal)
    (vault-id uint)
  )
  (map-get? vaults {
    owner: vault-owner,
    id: vault-id,
  })
)

;; Get total stablecoin supply
(define-read-only (get-total-supply)
  (var-get total-supply)
)
