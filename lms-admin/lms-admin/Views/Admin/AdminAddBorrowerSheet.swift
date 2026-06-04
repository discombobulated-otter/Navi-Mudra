import SwiftUI

// MARK: - Admin Add Borrower Sheet

struct AdminAddBorrowerSheet: View {
    @Binding var isPresented: Bool
    var viewModel: AdminViewModel

    // Basic Info
    @State private var firstName = ""
    @State private var middleName = ""
    @State private var lastName = ""
    @State private var email = ""
    @State private var phone = ""

    // Demographics
    @State private var gender = "Select"
    @State private var dateOfBirth: Date = {
        Calendar.current.date(byAdding: .year, value: -18, to: Date()) ?? Date()
    }()
    @State private var educationQualification = "Select"
    @State private var nationality = "Select"

    @State private var isSubmitting = false

    let genders = ["Select", "Male", "Female", "Other"]
    let educationOptions = [
        "Select", "High School", "Diploma", "B.Tech", "B.E.", "B.Sc",
        "B.Com", "B.A.", "M.Tech", "M.E.", "M.Sc", "MBA", "Ph.D.", "Other"
    ]
    let nationalityOptions = [
        "Select", "Indian", "American", "British", "Canadian",
        "Australian", "German", "French", "Japanese", "Singaporean", "Other"
    ]

    private var isOver18: Bool {
        guard let cutoff = Calendar.current.date(byAdding: .year, value: -18, to: Date()) else {
            return false
        }
        return dateOfBirth <= cutoff
    }

    private var isFormValid: Bool {
        !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        email.contains("@") &&
        !phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        gender != "Select" &&
        isOver18 &&
        educationQualification != "Select" &&
        nationality != "Select"
    }

    var body: some View {
        NavigationStack {
            Form {
                // MARK: Personal Information
                Section(header: Label("Personal Information", systemImage: "person.fill")) {
                    TextField("First Name *", text: $firstName)
                        .autocorrectionDisabled()

                    TextField("Middle Name (Optional)", text: $middleName)
                        .autocorrectionDisabled()

                    TextField("Last Name *", text: $lastName)
                        .autocorrectionDisabled()
                }

                // MARK: Date of Birth & Gender
                Section(header: Label("Demographics", systemImage: "calendar")) {
                    DatePicker(
                        "Date of Birth *",
                        selection: $dateOfBirth,
                        in: ...Calendar.current.date(byAdding: .year, value: -18, to: Date())!,
                        displayedComponents: .date
                    )

                    if !isOver18 {
                        Label("Must be at least 18 years old", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                            .font(.caption)
                    }

                    Picker("Gender *", selection: $gender) {
                        ForEach(genders, id: \.self) { Text($0) }
                    }
                }

                // MARK: Education & Nationality
                Section(header: Label("Background", systemImage: "graduationcap.fill")) {
                    Picker("Education *", selection: $educationQualification) {
                        ForEach(educationOptions, id: \.self) { Text($0) }
                    }

                    Picker("Nationality *", selection: $nationality) {
                        ForEach(nationalityOptions, id: \.self) { Text($0) }
                    }
                }

                // MARK: Contact
                Section(header: Label("Contact Details", systemImage: "phone.fill")) {
                    TextField("Email *", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    TextField("Phone *", text: $phone)
                        .keyboardType(.phonePad)
                }

                // MARK: Submit
                Section {
                    Button(action: submit) {
                        HStack {
                            Spacer()
                            if isSubmitting {
                                ProgressView().tint(.white)
                            } else {
                                Text("Create Borrower Account")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.white)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(isFormValid ? AppTheme.Colors.success : Color.gray.opacity(0.4))
                    .disabled(!isFormValid || isSubmitting)
                }
            }
            .navigationTitle("Add Borrower")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                            .symbolRenderingMode(.hierarchical)
                    }
                    .accessibilityLabel("Close")
                }
            }
        }
        .presentationDetents([.large])
    }

    private func submit() {
        isSubmitting = true
        Task {
            let isoDate: String? = {
                let fmt = ISO8601DateFormatter()
                fmt.formatOptions = [.withFullDate]
                return fmt.string(from: dateOfBirth)
            }()

            await viewModel.addBorrower(
                firstName: firstName,
                middleName: middleName.isEmpty ? nil : middleName,
                lastName: lastName,
                email: email,
                phone: phone,
                gender: gender,
                dateOfBirth: isoDate,
                educationQualification: educationQualification,
                nationality: nationality
            )
            isSubmitting = false
            isPresented = false
        }
    }
}
