# SecureLink

**Decentralized Encrypted Messaging Protocol**
Built for **Bitcoin Layer 2** via the **Stacks Blockchain**

---

## 📖 Overview

**SecureLink** is a **trustless, blockchain-anchored messaging protocol** that enables **verifiable, off-chain encrypted communication** with **immutable on-chain proof of delivery**. It combines **Bitcoin finality** with **cryptographic message integrity**, allowing users to exchange verifiable messages without revealing content on-chain.

This protocol is designed for **privacy-preserving business communication**, **multi-sig coordination**, and **legal document verification**, where **auditability** and **confidentiality** are equally critical.

---

## ⚙️ Key Features

* **Off-chain Encryption, On-chain Proof:** Message content is encrypted and stored off-chain; only its SHA-256 hash is anchored on-chain.
* **Bitcoin Finality via Stacks:** Uses Stacks’ settlement to inherit Bitcoin’s immutability guarantees.
* **Verifiable Integrity:** Anyone can cryptographically verify that a message existed at a given block height without exposing its contents.
* **Traceable Audit Trail:** Each message has immutable metadata—sender, recipient, timestamp, and verification count.
* **Privacy-Preserving Validation:** Message authenticity can be proven via hash comparison without decrypting or exposing the original message.
* **Owner-Controlled Versioning:** Supports contract version updates with owner authorization for forward compatibility.

---

## 🧩 System Overview

SecureLink operates as a hybrid **off-chain + on-chain messaging verification layer**:

1. **Off-chain:**

   * Messages are encrypted using symmetric or asymmetric encryption (AES, RSA, etc.).
   * A SHA-256 hash of the encrypted payload is generated and prepared for on-chain anchoring.

2. **On-chain:**

   * The sender invokes `send-message(recipient, message-hash)` to store immutable proof of the message.
   * The contract records the sender, recipient, message hash, timestamp, and block height.
   * Verification can later be performed by comparing the original message hash via `verify-message`.

3. **Verification:**

   * Recipients or third parties can submit a message hash to confirm message authenticity.
   * Each successful verification updates the message’s audit trail and increments its verification count.

This design ensures **zero message exposure**, **provable delivery**, and **verifiable origin** while maintaining **on-chain transparency** and **off-chain privacy**.

---

## 🏗️ Contract Architecture

| Component                   | Description                                                                           |
| --------------------------- | ------------------------------------------------------------------------------------- |
| **Constants & Error Codes** | Defines access control and standard error responses.                                  |
| **Data Variables**          | Tracks total messages, contract version, and user statistics.                         |
| **Maps**                    | Persistent structures for storing message data, user counts, and verification states. |
| **Private Helpers**         | Validation logic for principals, message hashes, and internal counters.               |
| **Core Public Functions**   | Implements core messaging and verification logic.                                     |
| **Read-Only Queries**       | Provides metadata, counts, and verification insights without modifying state.         |
| **Admin Controls**          | Allows the contract owner to update versioning in a controlled manner.                |

### Data Maps

* **`messages`** – Stores immutable message metadata:

  ```clarity
  {
    message-id: uint,
    sender: principal,
    recipient: principal,
    message-hash: (buff 32),
    timestamp: uint,
    block-height: uint,
    verified: bool
  }
  ```

* **`user-message-count`** – Tracks how many messages each user has sent.

* **`message-verification`** – Maintains message verification history and count per hash.

---

## 🔄 Core Functions

| Function                                    | Description                                          |
| ------------------------------------------- | ---------------------------------------------------- |
| `send-message(recipient, message-hash)`     | Anchors a new message hash to the blockchain.        |
| `verify-message(message-id, provided-hash)` | Validates a message’s integrity via hash comparison. |
| `get-message-info(message-id)`              | Returns complete message metadata.                   |
| `get-user-message-count(user)`              | Returns total messages sent by a given principal.    |
| `message-hash-exists(hash)`                 | Checks if a message hash exists.                     |
| `get-verification-count(hash)`              | Returns how many times a message hash was verified.  |
| `update-contract-version(new-version)`      | Owner-only method to bump contract version.          |

---

## 🔐 Data Flow Summary

1. **Message Creation**

   * User encrypts message → generates SHA-256 hash → calls `send-message`.
   * Contract assigns a message ID and stores metadata on-chain.

2. **Verification**

   * Recipient recomputes message hash → calls `verify-message`.
   * If hashes match, contract marks message as verified and increments audit counter.

3. **Querying**

   * Any user or system component can audit message metadata, counts, and version via read-only functions.

---

## 🧠 Security & Design Principles

* **No Plaintext Storage:** Message content is never stored or transmitted on-chain.
* **Immutable Proof:** Message metadata and hashes are immutable once recorded.
* **Minimal Trust:** No intermediaries; integrity relies on deterministic cryptographic proofs.
* **Non-Repudiation:** On-chain timestamps and sender principal serve as irrefutable proof of authorship.
* **Extensible Architecture:** Designed to integrate with off-chain messaging apps, secure DAOs, or legal verification frameworks.

---

## 🧩 Example Workflow

1. **Alice → Bob:**

   * Encrypts a message: `"Confidential Terms V1"` → produces hash `H1`.
   * Calls `send-message(Bob, H1)` → on-chain record created.

2. **Bob:**

   * Receives encrypted message, decrypts locally, recomputes hash `H1`.
   * Calls `verify-message(message-id, H1)` → on-chain verification recorded.

3. **Auditor:**

   * Queries `get-message-info(message-id)` to confirm metadata and proof of existence.

---

## 🧭 Future Extensions

* **End-to-End Encrypted Off-Chain Storage Layer:** IPFS or Gaia integration for encrypted payload hosting.
* **Multi-Party Verification:** Allow multiple signatures per message for multi-sig coordination.
* **DAO Messaging Bridge:** Governance integration for on-chain proposal communications.
* **Event Hooks:** Emit Clarity events for message delivery and verification events.

---

## 📜 License

SecureLink is released under the **MIT License**.
Use, modify, and integrate freely with proper attribution.

**SecureLink:** Provably secure messaging with Bitcoin-level immutability — **Zero exposure, full verifiability.**
