;; Food Safety Certification & Supply Chain Tracking System Contract
;; A decentralized blockchain platform for managing food safety certifications,
;; supply chain traceability, and inspector credentials with immutable audit trails

;; Error codes for contract operations
(define-constant ERR-UNAUTHORIZED-ACCESS (err u1001))
(define-constant ERR-PRODUCT-NOT-FOUND (err u1002))
(define-constant ERR-CERTIFICATE-NOT-FOUND (err u1003))
(define-constant ERR-INVALID-CERTIFICATE-TYPE (err u1004))
(define-constant ERR-PRODUCT-ALREADY-EXISTS (err u1005))
(define-constant ERR-CERTIFICATE-EXPIRED (err u1006))
(define-constant ERR-INSPECTOR-NOT-AUTHORIZED (err u1007))
(define-constant ERR-INVALID-INPUT (err u1008))
(define-constant ERR-CERTIFICATE-ALREADY-ISSUED (err u1009))
(define-constant ERR-SUPPLY-CHAIN-EVENT-NOT-FOUND (err u1010))

;; Contract owner for administrative functions
(define-constant contract-owner tx-sender)

;; Supported certification standards
(define-constant cert-type-organic u1)
(define-constant cert-type-halal u2)
(define-constant cert-type-kosher u3)
(define-constant cert-type-non-gmo u4)
(define-constant cert-type-fair-trade u5)
(define-constant cert-type-gluten-free u6)
(define-constant cert-type-vegan u7)

;; Registry storing all registered food products with complete metadata
(define-map product-registry
    { product-id: (string-ascii 64) }
    {
        producer: principal,
        name: (string-utf8 256),
        category: (string-ascii 32),
        origin: (string-utf8 128),
        production-date: uint,
        batch-number: (string-ascii 32),
        is-active: bool,
        registered-at: uint
    }
)

;; Storage for issued certifications with validation details
(define-map certificate-storage
    { product-id: (string-ascii 64), cert-type: uint }
    {
        inspector: principal,
        issued-at: uint,
        expires-at: uint,
        document-hash: (buff 32),
        is-valid: bool,
        notes: (string-utf8 512)
    }
)

;; Registry of authorized inspectors per certification type
(define-map inspector-registry
    { inspector: principal, cert-type: uint }
    {
        authorized-by: principal,
        authorized-at: uint,
        is-active: bool,
        name: (string-utf8 128)
    }
)

;; Supply chain event log for complete traceability
(define-map supply-chain-log
    { product-id: (string-ascii 64), event-id: uint }
    {
        event-type: (string-ascii 32),
        location: (string-utf8 128),
        timestamp: uint,
        handler: principal,
        notes: (string-utf8 256),
        temperature: (optional int),
        humidity: (optional uint)
    }
)

;; Audit trail for all certification actions
(define-map certification-history
    { product-id: (string-ascii 64), history-id: uint }
    {
        cert-type: uint,
        action: (string-ascii 32),
        timestamp: uint,
        performed-by: principal,
        reason: (string-utf8 512)
    }
)

;; State variables for ID generation and contract control
(define-data-var next-event-id uint u1)
(define-data-var next-history-id uint u1)
(define-data-var contract-active bool true)

;; Validates string length within specified range
(define-private (is-valid-ascii-length (input (string-ascii 64)) (min uint) (max uint))
    (let ((length (len input)))
        (and (>= length min) (<= length max))
    )
)

;; Validates UTF-8 string meets minimum length requirement
(define-private (is-valid-utf8-256 (input (string-utf8 256)) (min uint))
    (>= (len input) min)
)

;; Validates UTF-8 string with 128 character limit
(define-private (is-valid-utf8-128 (input (string-utf8 128)) (min uint))
    (>= (len input) min)
)

;; Validates UTF-8 string with 512 character limit
(define-private (is-valid-utf8-512 (input (string-utf8 512)) (min uint))
    (>= (len input) min)
)

;; Validates ASCII string with 32 character limit
(define-private (is-valid-ascii-32 (input (string-ascii 32)) (min uint))
    (>= (len input) min)
)

;; Validates batch number format and length constraints
(define-private (is-valid-batch-number (batch (string-ascii 32)))
    (and 
        (> (len batch) u0)
        (<= (len batch) u32)
    )
)

;; Validates temperature reading within acceptable range
(define-private (is-valid-temperature (temp (optional int)))
    (match temp
        value (and (>= value -100) (<= value 100))
        true
    )
)

;; Validates humidity percentage is within valid range
(define-private (is-valid-humidity (humidity (optional uint)))
    (match humidity
        value (<= value u100)
        true
    )
)

;; Validates certificate document hash is not empty
(define-private (is-valid-document-hash (hash (buff 32)))
    (> (len hash) u0)
)

;; Sanitizes batch number input for security
(define-private (sanitize-batch-number (batch (string-ascii 32)))
    (if (is-valid-batch-number batch)
        batch
        "SANITIZED-BATCH"
    )
)

;; Retrieves complete product information from registry
(define-read-only (get-product-info (product-id (string-ascii 64)))
    (map-get? product-registry { product-id: product-id })
)

;; Gets valid certification if active and not expired
(define-read-only (get-valid-certificate (product-id (string-ascii 64)) (cert-type uint))
    (let ((cert (map-get? certificate-storage { product-id: product-id, cert-type: cert-type })))
        (match cert
            data (if (and (get is-valid data) (>= (get expires-at data) block-height))
                    (some data)
                    none)
            none
        )
    )
)

;; Checks if inspector is authorized for certification type
(define-read-only (is-inspector-authorized (inspector principal) (cert-type uint))
    (match (map-get? inspector-registry { inspector: inspector, cert-type: cert-type })
        auth (get is-active auth)
        false
    )
)

;; Retrieves all active certifications for a product
(define-read-only (get-all-certifications (product-id (string-ascii 64)))
    (let ((organic (get-valid-certificate product-id cert-type-organic))
          (halal (get-valid-certificate product-id cert-type-halal))
          (kosher (get-valid-certificate product-id cert-type-kosher))
          (non-gmo (get-valid-certificate product-id cert-type-non-gmo))
          (fair-trade (get-valid-certificate product-id cert-type-fair-trade))
          (gluten-free (get-valid-certificate product-id cert-type-gluten-free))
          (vegan (get-valid-certificate product-id cert-type-vegan)))
        {
            organic: organic,
            halal: halal,
            kosher: kosher,
            non-gmo: non-gmo,
            fair-trade: fair-trade,
            gluten-free: gluten-free,
            vegan: vegan
        }
    )
)

;; Retrieves specific supply chain event details
(define-read-only (get-supply-chain-event (product-id (string-ascii 64)) (event-id uint))
    (map-get? supply-chain-log { product-id: product-id, event-id: event-id })
)

;; Retrieves specific certification history entry
(define-read-only (get-history-entry (product-id (string-ascii 64)) (history-id uint))
    (map-get? certification-history { product-id: product-id, history-id: history-id })
)

;; Validates certification type is within supported range
(define-read-only (is-valid-cert-type (cert-type uint))
    (and (>= cert-type u1) (<= cert-type u7))
)

;; Checks if product exists in registry
(define-read-only (product-exists (product-id (string-ascii 64)))
    (is-some (map-get? product-registry { product-id: product-id }))
)

;; Registers a new food product with complete details
(define-public (register-product 
    (product-id (string-ascii 64))
    (name (string-utf8 256))
    (category (string-ascii 32))
    (origin (string-utf8 128))
    (production-date uint)
    (batch-number (string-ascii 32)))
    (begin
        (asserts! (is-valid-ascii-length product-id u1 u64) ERR-INVALID-INPUT)
        (asserts! (is-valid-utf8-256 name u1) ERR-INVALID-INPUT)
        (asserts! (is-valid-ascii-32 category u1) ERR-INVALID-INPUT)
        (asserts! (is-valid-utf8-128 origin u1) ERR-INVALID-INPUT)
        (asserts! (> production-date u0) ERR-INVALID-INPUT)
        (asserts! (is-valid-batch-number batch-number) ERR-INVALID-INPUT)
        (asserts! (var-get contract-active) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none (map-get? product-registry { product-id: product-id })) ERR-PRODUCT-ALREADY-EXISTS)
        
        (let ((sanitized-batch (sanitize-batch-number batch-number)))
            (map-set product-registry
                { product-id: product-id }
                {
                    producer: tx-sender,
                    name: name,
                    category: category,
                    origin: origin,
                    production-date: production-date,
                    batch-number: sanitized-batch,
                    is-active: true,
                    registered-at: block-height
                }
            )
            
            (let ((current-event-id (var-get next-event-id)))
                (map-set supply-chain-log
                    { product-id: product-id, event-id: current-event-id }
                    {
                        event-type: "PRODUCTION",
                        location: origin,
                        timestamp: block-height,
                        handler: tx-sender,
                        notes: u"Product registered and manufactured",
                        temperature: none,
                        humidity: none
                    }
                )
                (var-set next-event-id (+ current-event-id u1))
            )
            
            (ok product-id)
        )
    )
)

;; Authorizes inspector for specific certification type
(define-public (authorize-inspector 
    (inspector principal)
    (cert-type uint)
    (inspector-name (string-utf8 128)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-cert-type cert-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (is-valid-utf8-128 inspector-name u1) ERR-INVALID-INPUT)
        (asserts! (not (is-eq inspector 'SP000000000000000000002Q6VF78)) ERR-INVALID-INPUT)
        
        (map-set inspector-registry
            { inspector: inspector, cert-type: cert-type }
            {
                authorized-by: tx-sender,
                authorized-at: block-height,
                is-active: true,
                name: inspector-name
            }
        )
        
        (ok true)
    )
)

;; Revokes inspector authorization
(define-public (revoke-inspector (inspector principal) (cert-type uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-cert-type cert-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (not (is-eq inspector 'SP000000000000000000002Q6VF78)) ERR-INVALID-INPUT)
        
        (match (map-get? inspector-registry { inspector: inspector, cert-type: cert-type })
            auth (begin
                (map-set inspector-registry
                    { inspector: inspector, cert-type: cert-type }
                    (merge auth { is-active: false })
                )
                (ok true)
            )
            ERR-INSPECTOR-NOT-AUTHORIZED
        )
    )
)

;; Issues new food safety certification
(define-public (issue-certificate
    (product-id (string-ascii 64))
    (cert-type uint)
    (expires-at uint)
    (document-hash (buff 32))
    (notes (string-utf8 512)))
    (begin
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        (asserts! (is-valid-cert-type cert-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (> expires-at block-height) ERR-INVALID-INPUT)
        (asserts! (is-valid-document-hash document-hash) ERR-INVALID-INPUT)
        (asserts! (is-valid-utf8-512 notes u1) ERR-INVALID-INPUT)
        (asserts! (is-inspector-authorized tx-sender cert-type) ERR-INSPECTOR-NOT-AUTHORIZED)
        (asserts! (is-none (get-valid-certificate product-id cert-type)) ERR-CERTIFICATE-ALREADY-ISSUED)
        
        (map-set certificate-storage
            { product-id: product-id, cert-type: cert-type }
            {
                inspector: tx-sender,
                issued-at: block-height,
                expires-at: expires-at,
                document-hash: document-hash,
                is-valid: true,
                notes: notes
            }
        )
        
        (let ((current-history-id (var-get next-history-id)))
            (map-set certification-history
                { product-id: product-id, history-id: current-history-id }
                {
                    cert-type: cert-type,
                    action: "ISSUED",
                    timestamp: block-height,
                    performed-by: tx-sender,
                    reason: notes
                }
            )
            (var-set next-history-id (+ current-history-id u1))
        )
        
        (ok true)
    )
)

;; Renews existing certification with new expiration date
(define-public (renew-certificate
    (product-id (string-ascii 64))
    (cert-type uint)
    (new-expires-at uint)
    (new-document-hash (buff 32))
    (notes (string-utf8 512)))
    (begin
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        (asserts! (is-valid-cert-type cert-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (> new-expires-at block-height) ERR-INVALID-INPUT)
        (asserts! (is-valid-document-hash new-document-hash) ERR-INVALID-INPUT)
        (asserts! (is-valid-utf8-512 notes u1) ERR-INVALID-INPUT)
        (asserts! (is-inspector-authorized tx-sender cert-type) ERR-INSPECTOR-NOT-AUTHORIZED)
        
        (match (map-get? certificate-storage { product-id: product-id, cert-type: cert-type })
            cert (begin
                (map-set certificate-storage
                    { product-id: product-id, cert-type: cert-type }
                    (merge cert
                        {
                            inspector: tx-sender,
                            issued-at: block-height,
                            expires-at: new-expires-at,
                            document-hash: new-document-hash,
                            is-valid: true,
                            notes: notes
                        }
                    )
                )
                
                (let ((current-history-id (var-get next-history-id)))
                    (map-set certification-history
                        { product-id: product-id, history-id: current-history-id }
                        {
                            cert-type: cert-type,
                            action: "RENEWED",
                            timestamp: block-height,
                            performed-by: tx-sender,
                            reason: notes
                        }
                    )
                    (var-set next-history-id (+ current-history-id u1))
                )
                
                (ok true)
            )
            ERR-CERTIFICATE-NOT-FOUND
        )
    )
)

;; Revokes certificate for violations or non-compliance
(define-public (revoke-certificate
    (product-id (string-ascii 64))
    (cert-type uint)
    (reason (string-utf8 256)))
    (begin
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        (asserts! (is-valid-cert-type cert-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (is-valid-utf8-256 reason u1) ERR-INVALID-INPUT)
        (asserts! (is-inspector-authorized tx-sender cert-type) ERR-INSPECTOR-NOT-AUTHORIZED)
        
        (match (map-get? certificate-storage { product-id: product-id, cert-type: cert-type })
            cert (begin
                (map-set certificate-storage
                    { product-id: product-id, cert-type: cert-type }
                    (merge cert { is-valid: false })
                )
                
                (let ((current-history-id (var-get next-history-id)))
                    (map-set certification-history
                        { product-id: product-id, history-id: current-history-id }
                        {
                            cert-type: cert-type,
                            action: "REVOKED",
                            timestamp: block-height,
                            performed-by: tx-sender,
                            reason: reason
                        }
                    )
                    (var-set next-history-id (+ current-history-id u1))
                )
                
                (ok true)
            )
            ERR-CERTIFICATE-NOT-FOUND
        )
    )
)

;; Adds supply chain event with environmental data
(define-public (add-supply-chain-event
    (product-id (string-ascii 64))
    (event-type (string-ascii 32))
    (location (string-utf8 128))
    (notes (string-utf8 256))
    (temperature (optional int))
    (humidity (optional uint)))
    (begin
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        (asserts! (is-valid-ascii-32 event-type u1) ERR-INVALID-INPUT)
        (asserts! (is-valid-utf8-128 location u1) ERR-INVALID-INPUT)
        (asserts! (is-valid-utf8-256 notes u0) ERR-INVALID-INPUT)
        (asserts! (is-valid-temperature temperature) ERR-INVALID-INPUT)
        (asserts! (is-valid-humidity humidity) ERR-INVALID-INPUT)
        
        (let ((product (unwrap! (get-product-info product-id) ERR-PRODUCT-NOT-FOUND)))
            (asserts! (or 
                (is-eq tx-sender (get producer product))
                (or (is-inspector-authorized tx-sender cert-type-organic)
                    (or (is-inspector-authorized tx-sender cert-type-halal)
                        (or (is-inspector-authorized tx-sender cert-type-kosher)
                            (or (is-inspector-authorized tx-sender cert-type-non-gmo)
                                (or (is-inspector-authorized tx-sender cert-type-fair-trade)
                                    (or (is-inspector-authorized tx-sender cert-type-gluten-free)
                                        (is-inspector-authorized tx-sender cert-type-vegan))))))))
                ERR-UNAUTHORIZED-ACCESS)
        )
        
        (let ((current-event-id (var-get next-event-id))
              (safe-notes (if (> (len notes) u0) notes u"Event recorded"))
              (validated-temp (if (is-valid-temperature temperature) temperature none))
              (validated-humidity (if (is-valid-humidity humidity) humidity none)))
            (map-set supply-chain-log
                { product-id: product-id, event-id: current-event-id }
                {
                    event-type: event-type,
                    location: location,
                    timestamp: block-height,
                    handler: tx-sender,
                    notes: safe-notes,
                    temperature: validated-temp,
                    humidity: validated-humidity
                }
            )
            (var-set next-event-id (+ current-event-id u1))
            (ok current-event-id)
        )
    )
)

;; Updates product active status
(define-public (update-product-status (product-id (string-ascii 64)) (new-status bool))
    (begin
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        
        (let ((product (unwrap! (get-product-info product-id) ERR-PRODUCT-NOT-FOUND)))
            (asserts! (is-eq tx-sender (get producer product)) ERR-UNAUTHORIZED-ACCESS)
            
            (map-set product-registry
                { product-id: product-id }
                (merge product { is-active: new-status })
            )
            
            (ok true)
        )
    )
)

;; Batch verification for organic certifications
(define-public (batch-verify-organic 
    (product-ids (list 10 (string-ascii 64))))
    (ok (map verify-organic product-ids))
)

;; Batch verification for halal certifications
(define-public (batch-verify-halal 
    (product-ids (list 10 (string-ascii 64))))
    (ok (map verify-halal product-ids))
)

;; Batch verification for kosher certifications
(define-public (batch-verify-kosher 
    (product-ids (list 10 (string-ascii 64))))
    (ok (map verify-kosher product-ids))
)

;; Helper function to verify organic certification
(define-private (verify-organic (product-id (string-ascii 64)))
    {
        product-id: product-id,
        is-certified: (is-some (get-valid-certificate product-id cert-type-organic))
    }
)

;; Helper function to verify halal certification
(define-private (verify-halal (product-id (string-ascii 64)))
    {
        product-id: product-id,
        is-certified: (is-some (get-valid-certificate product-id cert-type-halal))
    }
)

;; Helper function to verify kosher certification
(define-private (verify-kosher (product-id (string-ascii 64)))
    {
        product-id: product-id,
        is-certified: (is-some (get-valid-certificate product-id cert-type-kosher))
    }
)

;; Generic single certification verification
(define-private (verify-single-cert (product-id (string-ascii 64)) (cert-type uint))
    {
        product-id: product-id,
        is-certified: (is-some (get-valid-certificate product-id cert-type))
    }
)

;; Transfers product ownership to new producer
(define-public (transfer-ownership 
    (product-id (string-ascii 64))
    (new-producer principal))
    (begin
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        (asserts! (not (is-eq new-producer 'SP000000000000000000002Q6VF78)) ERR-INVALID-INPUT)
        
        (let ((product (unwrap! (get-product-info product-id) ERR-PRODUCT-NOT-FOUND)))
            (asserts! (is-eq tx-sender (get producer product)) ERR-UNAUTHORIZED-ACCESS)
            
            (map-set product-registry
                { product-id: product-id }
                (merge product { producer: new-producer })
            )
            
            (let ((current-event-id (var-get next-event-id)))
                (map-set supply-chain-log
                    { product-id: product-id, event-id: current-event-id }
                    {
                        event-type: "OWNERSHIP-TRANSFER",
                        location: u"Transfer Location",
                        timestamp: block-height,
                        handler: tx-sender,
                        notes: u"Ownership transferred",
                        temperature: none,
                        humidity: none
                    }
                )
                (var-set next-event-id (+ current-event-id u1))
            )
            
            (ok true)
        )
    )
)

;; Emergency suspension of contract operations
(define-public (emergency-suspend)
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (var-set contract-active false)
        (ok true)
    )
)

;; Resumes contract operations after emergency
(define-public (resume-operations)
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (var-set contract-active true)
        (ok true)
    )
)

;; Emergency certificate revocation by contract owner
(define-public (emergency-revoke-certificate
    (product-id (string-ascii 64))
    (cert-type uint)
    (reason (string-utf8 256)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        (asserts! (is-valid-cert-type cert-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (is-valid-utf8-256 reason u1) ERR-INVALID-INPUT)
        
        (match (map-get? certificate-storage { product-id: product-id, cert-type: cert-type })
            cert (begin
                (map-set certificate-storage
                    { product-id: product-id, cert-type: cert-type }
                    (merge cert { is-valid: false })
                )
                
                (let ((current-history-id (var-get next-history-id)))
                    (map-set certification-history
                        { product-id: product-id, history-id: current-history-id }
                        {
                            cert-type: cert-type,
                            action: "EMERGENCY-REVOKED",
                            timestamp: block-height,
                            performed-by: tx-sender,
                            reason: reason
                        }
                    )
                    (var-set next-history-id (+ current-history-id u1))
                )
                
                (ok true)
            )
            ERR-CERTIFICATE-NOT-FOUND
        )
    )
)

;; Retrieves products by producer - requires external indexing
(define-read-only (get-products-by-producer (producer principal))
    (ok "Requires external indexing for optimal performance")
)

;; Verifies certificate document hash integrity
(define-public (verify-document-hash 
    (product-id (string-ascii 64))
    (cert-type uint)
    (provided-hash (buff 32)))
    (begin
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        (asserts! (is-valid-cert-type cert-type) ERR-INVALID-CERTIFICATE-TYPE)
        (asserts! (is-valid-document-hash provided-hash) ERR-INVALID-INPUT)
        
        (match (get-valid-certificate product-id cert-type)
            cert (ok (is-eq (get document-hash cert) provided-hash))
            ERR-CERTIFICATE-NOT-FOUND
        )
    )
)

;; Checks if certification has expired
(define-read-only (is-certificate-expired (product-id (string-ascii 64)) (cert-type uint))
    (match (map-get? certificate-storage { product-id: product-id, cert-type: cert-type })
        cert (< (get expires-at cert) block-height)
        true
    )
)

;; Returns contract operational statistics
(define-read-only (get-contract-stats)
    {
        is-active: (var-get contract-active),
        next-event-id: (var-get next-event-id),
        next-history-id: (var-get next-history-id),
        current-block: block-height
    }
)

;; Validates product data integrity
(define-read-only (validate-product-integrity (product-id (string-ascii 64)))
    (match (get-product-info product-id)
        product (ok {
            exists: true,
            is-active: (get is-active product),
            producer: (get producer product),
            registered-at: (get registered-at product)
        })
        (ok {
            exists: false,
            is-active: false,
            producer: contract-owner,
            registered-at: u0
        })
    )
)

;; Verifies all certification types for a product
(define-public (verify-all-certifications (product-id (string-ascii 64)))
    (begin
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        
        (let ((organic-valid (is-some (get-valid-certificate product-id cert-type-organic)))
              (halal-valid (is-some (get-valid-certificate product-id cert-type-halal)))
              (kosher-valid (is-some (get-valid-certificate product-id cert-type-kosher)))
              (non-gmo-valid (is-some (get-valid-certificate product-id cert-type-non-gmo)))
              (fair-trade-valid (is-some (get-valid-certificate product-id cert-type-fair-trade)))
              (gluten-free-valid (is-some (get-valid-certificate product-id cert-type-gluten-free)))
              (vegan-valid (is-some (get-valid-certificate product-id cert-type-vegan))))
            (ok {
                product-id: product-id,
                organic: organic-valid,
                halal: halal-valid,
                kosher: kosher-valid,
                non-gmo: non-gmo-valid,
                fair-trade: fair-trade-valid,
                gluten-free: gluten-free-valid,
                vegan: vegan-valid,
                all-valid: (and organic-valid (and halal-valid (and kosher-valid (and non-gmo-valid (and fair-trade-valid (and gluten-free-valid vegan-valid))))))
            })
        )
    )
)

;; Verifies organic and non-GMO certifications together
(define-public (verify-organic-and-non-gmo (product-id (string-ascii 64)))
    (begin
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        
        (let ((organic-valid (is-some (get-valid-certificate product-id cert-type-organic)))
              (non-gmo-valid (is-some (get-valid-certificate product-id cert-type-non-gmo))))
            (ok {
                product-id: product-id,
                has-organic: organic-valid,
                has-non-gmo: non-gmo-valid,
                both-valid: (and organic-valid non-gmo-valid)
            })
        )
    )
)

;; Verifies religious dietary certifications
(define-public (verify-religious-certs (product-id (string-ascii 64)))
    (begin
        (asserts! (product-exists product-id) ERR-PRODUCT-NOT-FOUND)
        
        (let ((halal-valid (is-some (get-valid-certificate product-id cert-type-halal)))
              (kosher-valid (is-some (get-valid-certificate product-id cert-type-kosher))))
            (ok {
                product-id: product-id,
                has-halal: halal-valid,
                has-kosher: kosher-valid,
                has-religious-cert: (or halal-valid kosher-valid)
            })
        )
    )
)

;; Helper for fold operation on certification verification
(define-private (verify-cert-fold (cert-type uint) (accumulator (list 7 bool)))
    (unwrap-panic (as-max-len? 
        (append accumulator (is-some (get-valid-certificate "TEMP-ID" cert-type))) 
        u7))
)

;; Combines boolean results for verification
(define-private (combine-bools (current bool) (accumulator bool))
    (and current accumulator)
)

;; Single certification verification for analysis
(define-private (verify-single-for-analysis (product-id (string-ascii 64)) (cert-type uint))
    (is-some (get-valid-certificate product-id cert-type))
)

;; Initializes contract with default admin inspector
(define-public (initialize-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set inspector-registry
            { inspector: contract-owner, cert-type: cert-type-organic }
            {
                authorized-by: contract-owner,
                authorized-at: block-height,
                is-active: true,
                name: u"Contract Administrator - Default Inspector"
            }
        )
        
        (ok true)
    )
)