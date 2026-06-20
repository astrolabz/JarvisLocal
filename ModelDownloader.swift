import Foundation

@MainActor
class ModelDownloader: ObservableObject {
    @Published var downloadProgress: Double = 0.0
    @Published var isDownloading: Bool = false
    @Published var isModelReady: Bool = false
    @Published var errorMessage: String? = nil
    
    // URL del modello ultra-leggero Llama 3.2 1B Instruct quantizzato Q4_K_M
    private let modelURL = URL(string: "https://huggingface.co/bartowski/Llama-3.2-1B-Instruct-GGUF/resolve/main/Llama-3.2-1B-Instruct-Q4_K_M.gguf")!
    
    private var downloadTask: URLSessionDownloadTask?
    
    // Calcola dove salvare il file localmente nell'iPhone
    var localModelPath: URL {
        let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsDirectory.appendingPathComponent("jarvis_brain.gguf")
    }
    
    init() {
        // Verifica se il file esiste già da un avvio precedente
        self.isModelReady = FileManager.default.fileExists(atPath: localModelPath.path)
    }
    
    func startDownload() {
        guard !isModelReady else { return }
        guard !isDownloading else { return }
        
        isDownloading = true
        errorMessage = nil
        downloadProgress = 0.0
        
        let configuration = URLSessionConfiguration.default
        let session = URLSession(configuration: configuration, delegate: DownloadDelegate(parent: self), delegateQueue: OperationQueue.main)
        
        downloadTask = session.downloadTask(with: modelURL)
        downloadTask?.resume()
    }
}

// Delegate per tracciare i byte reali scaricati senza bloccare l'interfaccia
class DownloadDelegate: NSObject, URLSessionDownloadDelegate {
    let parent: ModelDownloader
    
    init(parent: ModelDownloader) {
        self.parent = parent
    }
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        
        let progress = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        DispatchQueue.main.async {
            self.parent.downloadProgress = progress
        }
    }
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        do {
            // Rimuove file corrotti pre-esistenti
            if FileManager.default.fileExists(atPath: parent.localModelPath.path) {
                try FileManager.default.removeItem(at: parent.localModelPath)
            }
            // Sposta il file scaricato dalla cartella temporanea a quella definitiva
            try FileManager.default.moveItem(at: location, to: parent.localModelPath)
            
            DispatchQueue.main.async {
                self.parent.isDownloading = false
                self.parent.isModelReady = true
            }
        } catch {
            DispatchQueue.main.async {
                self.parent.isDownloading = false
                self.parent.errorMessage = "Errore nel salvataggio del modello: \(error.localizedDescription)"
            }
        }
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error {
            DispatchQueue.main.async {
                self.parent.isDownloading = false
                self.parent.errorMessage = "Errore di rete: \(error.localizedDescription)"
            }
        }
    }
}