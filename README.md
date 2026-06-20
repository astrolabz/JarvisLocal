# 🤖 JarvisLocal - Natively Local AI Assistant for iOS

JarvisLocal è un'applicazione iOS nativa sperimentale progettata per portare un assistente IA stile **Jarvis completamente offline** direttamente sul chip Apple Silicon di un iPhone 14. 

Il progetto elimina completamente la necessità di server esterni, API a pagamento o connessioni internet costanti. Sfrutta l'inferenza locale tramite compilazione nativa del motore C++ di `llama.cpp` interfacciato direttamente con un'interfaccia reattiva in SwiftUI.

---

## 🚀 Caratteristiche Principali

* **Zero-Mock Architecture:** Nessun testo pre-impostato o simulazione di risposte. Il flusso dei dati è reale dal download del modello all'inferenza.
* **On-Device Inference:** Elaborazione locale dei prompt tramite `llama.cpp` ottimizzato per l'architettura ARM64 e l'Apple Neural Engine/GPU (Metal).
* **Dynamic Weight Loading:** Per evitare di appesantire il repository Git, l'applicazione scarica a runtime (al primo avvio) i pesi del modello direttamente da Hugging Face, salvandoli in modo persistente nella Sandbox dell'app.
* **Thread-Safe Concurrency:** Gestione del modello IA isolata tramite strutture moderne di Swift (`Actors`), garantendo che l'interfaccia utente (UI) rimanga a 60fps fissi senza freeze durante la generazione dei token.
* **Cloud Dev Pipeline:** Sviluppo interamente gestibile da ambienti non-Mac (come GitHub Codespaces) grazie a una pipeline CI/CD automatizzata tramite GitHub Actions.

---

## 🛠️ Stack Tecnologico

* **Frontend:** SwiftUI (iOS 17+)
* **Core Logico:** Swift Concurrency (Actors, AsyncStream)
* **Motore LLM:** `llama.cpp` (C++23) integrato tramite Swift Package Manager (SPM)
* **Modello predefinito:** `Llama-3.2-1B-Instruct-Q4_K_M.gguf` (~1.34 GB)
* **Pipeline CI/CD:** GitHub Actions (Runner macOS-14)
* **Ambiente di Virtualizzazione:** Appetize.io

---

## 📦 Struttura del Progetto

```text
JarvisLocal/
│
├── .github/
│   └── workflows/
│       └── ios-build.yml       # Configurazione CI/CD per il Mac Cloud di GitHub
│
├── JarvisCore/                 # Sorgenti dell'applicazione
│   ├── App/
│   │   └── JarvisApp.swift     # Entry Point dell'applicazione iOS
│   │
│   ├── Services/
│   │   ├── ModelDownloader.swift # Gestore download asincrono dei pesi GGUF
│   │   └── LlamaContext.swift    # Ponte Swift-to-C++ per l'inferenza locale
│   │
│   └── UI/
│       └── MainChatView.swift  # Interfaccia grafica di chat e configurazione
│
├── Package.swift               # Manifest di Swift Package Manager (Definizione Dipendenze)
└── README.md