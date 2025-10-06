;; Title: SecureLink - Decentralized Encrypted Messaging Protocol
;;
;; Summary:
;; A trustless, blockchain-anchored messaging system that enables verifiable 
;; off-chain encrypted communication with immutable on-chain proof of delivery.
;; Built for Bitcoin's Layer 2 security model via Stacks blockchain.
;;
;; Description:
;; SecureLink provides cryptographic message verification without exposing content,
;; leveraging Bitcoin's finality through Stacks. Users store message hashes on-chain
;; while keeping actual content encrypted off-chain, creating an auditable trail of
;; communications with provable timestamps. Perfect for secure multi-sig coordination,
;; legal document verification, and privacy-preserving business communications.
;;
;; TL;DR: Provably secure messaging with Bitcoin-level immutability, zero on-chain 
;; message exposure, and cryptographic verification anyone can audit.

;; ========================================
;; CONSTANTS & ERROR CODES
;; ========================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-MESSAGE (err u101))
(define-constant ERR-MESSAGE-NOT-FOUND (err u102))
(define-constant ERR-INVALID-HASH (err u103))
(define-constant ERR-INVALID-RECIPIENT (err u104))

;; ========================================
;; DATA STORAGE
;; ========================================

(define-data-var total-messages uint u0)
(define-data-var contract-version uint u1)

(define-map messages
  { message-id: uint }
  {
    sender: principal,
    recipient: principal,
    message-hash: (buff 32),
    timestamp: uint,
    block-height: uint,
    verified: bool
  }
)

(define-map user-message-count
  { user: principal }
  { count: uint }
)

(define-map message-verification
  { message-hash: (buff 32) }
  { 
    message-id: uint,
    verification-count: uint
  }
)

;; ========================================
;; PRIVATE HELPER FUNCTIONS
;; ========================================

(define-private (is-valid-hash (hash (buff 32)))
  (> (len hash) u0)
)

(define-private (is-valid-principal (user principal))
  (not (is-eq user 'SP000000000000000000002Q6VF78))
)

(define-private (increment-user-count (user principal))
  (let ((current-count (default-to u0 (get count (map-get? user-message-count { user: user })))))
    (map-set user-message-count 
      { user: user }
      { count: (+ current-count u1) }
    )
  )
)

;; ========================================
;; CORE PUBLIC FUNCTIONS
;; ========================================

;; @desc: Anchors an encrypted message hash to the blockchain
;; @param recipient: Address of the intended message recipient
;; @param message-hash: SHA256 hash of the encrypted message content
;; @returns: Message ID for future reference and verification
(define-public (send-message (recipient principal) (message-hash (buff 32)))
  (let 
    (
      (message-id (+ (var-get total-messages) u1))
      (current-block stacks-block-height)
    )
    ;; Input validation
    (asserts! (is-valid-principal recipient) ERR-INVALID-RECIPIENT)
    (asserts! (is-valid-hash message-hash) ERR-INVALID-HASH)
    (asserts! (not (is-eq tx-sender recipient)) ERR-UNAUTHORIZED)
    
    ;; Store message metadata on-chain
    (map-set messages
      { message-id: message-id }
      {
        sender: tx-sender,
        recipient: recipient,
        message-hash: message-hash,
        timestamp: current-block,
        block-height: current-block,
        verified: false
      }
    )
    
    ;; Initialize verification tracking
    (map-set message-verification
      { message-hash: message-hash }
      {
        message-id: message-id,
        verification-count: u1
      }
    )
    
    ;; Update system counters
    (var-set total-messages message-id)
    (increment-user-count tx-sender)
    
    (ok message-id)
  )
)

;; @desc: Verifies message integrity by comparing provided hash with stored hash
;; @param message-id: Unique identifier of the message to verify
;; @param provided-hash: Hash to verify against stored message hash
;; @returns: Boolean indicating verification success
(define-public (verify-message (message-id uint) (provided-hash (buff 32)))
  (let 
    (
      (message-data (unwrap! (map-get? messages { message-id: message-id }) ERR-MESSAGE-NOT-FOUND))
      (stored-hash (get message-hash message-data))
    )
    (asserts! (is-valid-hash provided-hash) ERR-INVALID-HASH)
    (asserts! (> message-id u0) ERR-INVALID-MESSAGE)
    
    (if (is-eq stored-hash provided-hash)
      (begin
        ;; Mark message as cryptographically verified
        (map-set messages
          { message-id: message-id }
          (merge message-data { verified: true })
        )
        ;; Increment verification counter
        (let ((current-verification (default-to { message-id: u0, verification-count: u0 } 
                                               (map-get? message-verification { message-hash: provided-hash }))))
          (map-set message-verification
            { message-hash: provided-hash }
            {
              message-id: message-id,
              verification-count: (+ (get verification-count current-verification) u1)
            }
          )
        )
        (ok true)
      )
      (ok false)
    )
  )
)

;; ========================================
;; READ-ONLY QUERY FUNCTIONS
;; ========================================

;; @desc: Retrieves complete message metadata
;; @param message-id: Unique message identifier
;; @returns: Full message details including sender, recipient, hash, and timestamp
(define-read-only (get-message-info (message-id uint))
  (begin
    (asserts! (> message-id u0) ERR-INVALID-MESSAGE)
    (ok (map-get? messages { message-id: message-id }))
  )
)

;; @desc: Gets total number of messages sent by a specific user
;; @param user: Principal address to query
;; @returns: Count of messages sent by the user
(define-read-only (get-user-message-count (user principal))
  (begin
    (asserts! (is-valid-principal user) ERR-INVALID-RECIPIENT)
    (ok (default-to u0 (get count (map-get? user-message-count { user: user }))))
  )
)

;; @desc: Returns total messages processed by the protocol
;; @returns: System-wide message count
(define-read-only (get-total-messages)
  (ok (var-get total-messages))
)

;; @desc: Checks current contract version
;; @returns: Version number for compatibility tracking
(define-read-only (get-contract-version)
  (ok (var-get contract-version))
)

;; @desc: Determines if a message hash exists in the system
;; @param hash: Message hash to search for
;; @returns: Boolean indicating hash presence
(define-read-only (message-hash-exists (hash (buff 32)))
  (begin
    (asserts! (is-valid-hash hash) ERR-INVALID-HASH)
    (ok (is-some (map-get? message-verification { message-hash: hash })))
  )
)

;; @desc: Gets number of times a hash has been verified
;; @param hash: Message hash to query
;; @returns: Verification count for audit trail
(define-read-only (get-verification-count (hash (buff 32)))
  (begin
    (asserts! (is-valid-hash hash) ERR-INVALID-HASH)
    (ok (default-to u0 (get verification-count (map-get? message-verification { message-hash: hash }))))
  )
)

;; ========================================
;; ADMIN FUNCTIONS
;; ========================================

;; @desc: Updates contract version (owner-only operation)
;; @param new-version: Version number to set
;; @returns: Success boolean
(define-public (update-contract-version (new-version uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> new-version (var-get contract-version)) ERR-INVALID-MESSAGE)
    (var-set contract-version new-version)
    (ok true)
  )
)