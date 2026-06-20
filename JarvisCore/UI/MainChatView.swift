import SwiftUI

// Struttura dati pulita per gestire la cronologia dei messaggi senza duplicati
struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    var text: String
    let sender: String
}

struct MainChatView: View {
    @StateObject private var downloader = ModelDownloader()
    // Istanza reale del nostro actor isolato per llama.cpp
    @State private var llamaContext = LlamaContext()
    
    @State private var messageText: String = ""
    @State private var chatMessages: [ChatMessage] = [
        ChatMessage(text: "Sistema operativo inizializzato. In attesa del core quantizzato...", sender: "Jarvis")
    ]
    
    @State private var isModelLoading: Bool = false
    @State private var isGenerating: Bool = false
    
    var body: some View {
        NavigationView {
            VStack {
                if downloader.isModelReady {
                    if isModelLoading {
                        // --- STATO DI CARICAMENTO IN RAM ---
                        VStack(spacing: 20) {
                            ProgressView()
                                .scaleEffect(1.5)
                            Text("Caricamento del Core neurale nella RAM dell'iPhone...")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .onAppear {
                            // Carica i pesi del modello GGUF nella memoria del chip
                            Task {
                                do {
                                    try await llamaContext.loadModel(at: downloader.localModelPath.path)
                                    isModelLoading = false
                                    chatMessages.append(ChatMessage(text: "Core LLM caricato in RAM con successo. Connessione offline stabilita. Sono ai tuoi ordini.", sender: "Jarvis"))
                                } catch {
                                    chatMessages.append(ChatMessage(text: "Errore critico hardware: \(error.localizedDescription)", sender: "Jarvis"))
                                    isModelLoading = false
                                }
                            }
                        }
                    } else {
                        // --- INTERFACCIA DI CHAT ATTIVA (ZERO MOCK) ---
                        ScrollViewReader { proxy in
                            ScrollView {
                                LazyVStack(alignment: .leading, spacing: 12) {
                                    ForEach(chatMessages) { message in
                                        HStack {
                                            if message.sender == "Tu" { Spacer() }
                                            
                                            Text("\(message.sender): \(message.text)")
                                                .padding(10)
                                                .background(message.sender == "Tu" ? Color.blue.opacity(0.15) : Color.gray.opacity(0.1))
                                                .cornerRadius(8)
                                                .textSelection(.enabled)
                                            
                                            if message.sender != "Tu" { Spacer() }
                                        }
                                        .id(message.id)
                                    }
                                }
                                .padding()
                            }
                            // Autoscroll automatico all'ultimo token ricevuto
                            .onChange(of: chatMessages) { _, newValue in
                                if let lastMessage = newValue.last {
                                    withAnimation {
                                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                                    }
                                }
                            }
                            
                            // Barra inferiore di Input/Invio prompt
                            HStack {
                                TextField(isGenerating ? "Jarvis sta elaborando..." : "Immetti comando...", text: $messageText)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(minHeight: 30)
                                    .disabled(isGenerating)
                                
                                Button(action: sendMessage) {
                                    if isGenerating {
                                        ProgressView()
                                    } else {
                                        Image(systemName: "paperplane.fill")
                                            .foregroundColor(.blue)
                                    }
                                }
                                .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isGenerating)
                            }
                            .padding()
                        }
                    }
                } else {
                    // --- SCHERMATA DI DOWNLOAD DA HUGGING FACE ---
                    VStack(spacing: 20) {
                        Image(systemName: "brain.head.profile")
                            .font(.system(size: 80))
                            .foregroundColor(.blue)
                        
                        Text("Jarvis: Core Mancante")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("Per funzionare offline, l'applicazione deve scaricare Llama 3.2 (1.3 GB) direttamente da Hugging Face.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        if downloader.isDownloading {
                            VStack {
                                ProgressView(value: downloader.downloadProgress) {
                                    Text("Download in corso: \(Int(downloader.downloadProgress * 100))%")
                                        .font(.caption)
                                }
                                .progressViewStyle(.linear)
                                .padding()
                            }
                        } else {
                            Button(action: {
                                downloader.startDownload()
                            }) {
                                Text("Inizia Inizializzazione")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                    .padding()
                                    .frame(maxWidth: .infinity)
                                    .background(Color.blue)
                                    .cornerRadius(10)
                            }
                            .padding(.horizontal, 40)
                        }
                        
                        if let error = downloader.errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                                .padding()
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("JARVIS CORE")
            .navigationBarTitleDisplayMode(.inline)
        }
        .onAppear {
            if downloader.isModelReady { isModelLoading = true }
        }
        // Intercetta se il download finisce mentre l'utente guarda lo schermo
        .onChange(of: downloader.isModelReady) { _, ready in
            if ready { isModelLoading = true }
        }
    }
    
    // Invia il prompt ed estrae lo stream dei token in tempo reale da llama.cpp
    private func sendMessage() {
        let cleanedInput = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedInput.isEmpty else { return }
        
        // 1. Aggiungi il messaggio dell'utente alla lista
        chatMessages.append(ChatMessage(text: cleanedInput, sender: "Tu"))
        messageText = ""
        isGenerating = true
        
        // 2. Alloca lo spazio per la risposta progressiva di Jarvis
        let responsePlaceholder = ChatMessage(text: "", sender: "Jarvis")
        chatMessages.append(responsePlaceholder)
        let jarvisMessageIndex = chatMessages.count - 1
        
        // 3. Avvia il thread asincrono per non bloccare la UI di iOS
        Task {
            let stream = await llamaContext.generateResponse(prompt: cleanedInput)
            
            var accumulatedText = ""
            for await token in stream {
                accumulatedText += token
                // Aggiorna la UI in tempo reale per ogni singolo token generato dal C++
                chatMessages[jarvisMessageIndex].text = accumulatedText
            }
            isGenerating = false
        }
    }
}