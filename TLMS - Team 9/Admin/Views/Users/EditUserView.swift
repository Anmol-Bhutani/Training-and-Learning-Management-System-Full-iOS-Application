import SwiftUI
import Combine

class EditUserViewModel: ObservableObject {
    @Published var name: String
    @Published var email: String
    @Published var role: String
    @Published var department: String // Added department
    let user: AdminUserModel
    
    init(user: AdminUserModel, allUsers: [AdminUserModel]) {
        self.user = user
        self.name = user.name
        self.email = user.email
        self.role = user.role
        self.department = user.department ?? "" // Added department init
    }
    
    func getUpdatedUser() -> AdminUserModel {
        return AdminUserModel(
            id: user.id,
            name: name,
            email: email,
            role: role,
            department: department.isEmpty ? nil : department, // Added department
            region: user.region,
            country: user.country,
            isActive: user.isActive
        )
    }
}

struct EditUserView: View {
    @Environment(\.presentationMode) var presentationMode
    @StateObject var viewModel: EditUserViewModel
    var onSave: (AdminUserModel) -> Void
    
    let roles = ["learner", "educator", "admin"]
    
    var body: some View {
        NavigationView {
            ZStack {
                AppColors.primaryGradient
                    .ignoresSafeArea()
                
                Form {
                    Section(header: Text("User Details")) {
                        TextField("Full Name", text: $viewModel.name)
                        
                        Picker("Department", selection: $viewModel.department) {
                            Text("None").tag("")
                            ForEach(Department.allCases) { dept in
                                Text(dept.rawValue).tag(dept.rawValue)
                            }
                        }
                        
                        TextField("Email", text: $viewModel.email)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.emailAddress)
                            .disabled(true) // Email usually shouldn't be changed easily
                            .foregroundColor(.gray)
                    }
                    
                    Section(header: Text("Role")) {
                        Picker("Role", selection: $viewModel.role) {
                            ForEach(roles, id: \.self) { role in
                                Text(role.capitalized).tag(role)
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Edit User")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(viewModel.getUpdatedUser())
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
}
