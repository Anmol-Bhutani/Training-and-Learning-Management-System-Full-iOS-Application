

import Foundation
import SwiftUI
import Combine
import Supabase
import UIKit
import Photos

@MainActor
final class CertificateViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var userName: String = "Loading..."
    @Published var userEmail: String = ""
    @Published var isSaving: Bool = false
    @Published var statusMessage: String?
    @Published var isError: Bool = false
    
    private let client = SupabaseService.shared.client
    
    // MARK: - Load User Profile
    func loadUserProfile() async {
        do {
            let session = try await client.auth.session
            let userId = session.user.id
            
            // Try to get user's full name from learnerprofiles
            struct LearnerProfile: Decodable {
                let full_name: String?
            }
            
            let profiles: [LearnerProfile] = try await client
                .from("learnerprofiles")
                .select("full_name")
                .eq("id", value: userId)
                .limit(1)
                .execute()
                .value
            
            if let profile = profiles.first, let name = profile.full_name, !name.isEmpty {
                userName = name
                print("✅ CertificateViewModel: Loaded user name: \(name)")
            } else {
                // Fallback to email
                userName = session.user.email ?? "Student"
                print("⚠️ CertificateViewModel: Using email as fallback name")
            }
            
            userEmail = session.user.email ?? ""
            
        } catch {
            print("❌ CertificateViewModel: Failed to load user profile: \(error)")
            userName = "Student"
        }
    }
    
    // MARK: - Save Certificate to Photos
    func saveCertificateToPhotos(image: UIImage) {
        print("💾 CertificateViewModel: Starting save to photos process...")
        isSaving = true
        statusMessage = "Requesting permission..."
        isError = false
        
        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            
            if status == .authorized || status == .limited {
                print("✅ CertificateViewModel: Permission granted")
                await self.performSave(image: image)
            } else {
                print("❌ CertificateViewModel: Permission denied (\(status))")
                self.isSaving = false
                self.statusMessage = "Permission denied. Please enable Photos access in Settings."
                self.isError = true
            }
        }
    }
    
    // MARK: - Share Certificate
    func shareCertificate(image: UIImage) {
        let activityVC = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        
        // Find the top-most view controller to present from
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {
            
            // Handle iPad popover
            if let popoverController = activityVC.popoverPresentationController {
                popoverController.sourceView = rootVC.view
                popoverController.sourceRect = CGRect(x: rootVC.view.bounds.midX, y: rootVC.view.bounds.midY, width: 0, height: 0)
                popoverController.permittedArrowDirections = []
            }
            
            rootVC.present(activityVC, animated: true)
        }
    }
    
    // MARK: - Print Certificate
    func printCertificate(image: UIImage) {
        let printInfo = UIPrintInfo(dictionary: nil)
        printInfo.outputType = .general
        printInfo.jobName = "Course Certificate"

        let printController = UIPrintInteractionController.shared
        printController.printInfo = printInfo
        printController.printingItem = image

        // Find the top-most view controller to present from
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootVC = windowScene.windows.first?.rootViewController {
            
            // Handle iPad
            if UIDevice.current.userInterfaceIdiom == .pad {
                printController.present(from: CGRect(x: rootVC.view.bounds.midX, y: rootVC.view.bounds.midY, width: 0, height: 0), in: rootVC.view, animated: true, completionHandler: nil)
            } else {
                printController.present(animated: true, completionHandler: nil)
            }
        }
    }
    
    private func performSave(image: UIImage) async {
        print("💾 CertificateViewModel: Performing save to album...")
        self.statusMessage = "Saving to Photos..."
        
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            print("✅ CertificateViewModel: Save successful!")
            self.statusMessage = "Certificate saved to Photos!"
            self.isError = false
            self.isSaving = false
        } catch {
            print("❌ CertificateViewModel: Save failed with error: \(error.localizedDescription)")
            self.statusMessage = "Failed to save: \(error.localizedDescription)"
            self.isError = true
            self.isSaving = false
        }
        
        // Clear message after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            self.statusMessage = nil
        }
    }
}
