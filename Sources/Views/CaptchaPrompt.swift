// Smithereen for iOS
// Copyright © 2026 Sergej Jaskiewicz
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import CustomAlert
import SwiftUI
import SmithereenAPI

private struct CaptchaPromptViewModifier: ViewModifier {
    @Binding var captchaPrompt: CaptchaPrompt?

    @State private var answer: String = ""

    private func submit(_ prompt: CaptchaPrompt) {
        if !answer.isEmpty {
            prompt.submit(answer)
            answer = ""
        }
    }

    private func cancel(_ prompt: CaptchaPrompt) {
        prompt.cancel()
        answer = ""
    }

    func body(content: Content) -> some View {
        content
            .customAlert(
                "The action is being performed too often",
                item: $captchaPrompt,
            ) { prompt in
                let captcha = prompt.captcha

                Text(verbatim: captcha.hint)
                CaptchImageView(captcha)
                CaptchaTextField(answer: $answer) {
                    submit(prompt)
                }
                .frame(width: captcha.sizeForDisplay.width)
            } actions: { prompt in
                MultiButton {
                    Button("Cancel", role: .cancel) {
                        cancel(prompt)
                    }
                    Button("Submit") {
                        submit(prompt)
                    }
                    .disabled(answer.isEmpty)
                }
            }
            .configureCustomAlert(.default.alert(.default.alignment(.center)))
            .colorScheme(.light)
    }
}

extension Captcha {
    var sizeForDisplay: CGSize {
        let aspectRatio = CGFloat(width) / CGFloat(height)
        let captchaWidth: CGFloat = 260
        let captchaHeight = captchaWidth / aspectRatio
        return CGSize(width: captchaWidth, height: captchaHeight)
    }
}

private struct CaptchImageView: View {
    private var captcha: Captcha
    @StateObject private var viewModel: AsyncImageViewModel

    init(_ captcha: Captcha) {
        self.captcha = captcha
        _viewModel = StateObject(
            wrappedValue: AsyncImageViewModel(
                sizes: ImageSizes(size: captcha.sizeForDisplay, url: captcha.url)
            )
        )
    }

    var body: some View {
        let size = captcha.sizeForDisplay
        CacheableAsyncImage(
            size: size,
            viewModel: viewModel,
            cachePolicy: .reloadIgnoringLocalCacheData,
            content: { image in
                image
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            },
            placeholder: {
                Color.clear
            },
        )
        .frame(width: size.width, height: size.height)
        .padding()
    }
}

private struct CaptchaTextField: View {
    @Binding var answer: String
    var submit: () -> Void
    @FocusState private var textFieldFocused

    var body: some View {
        TextField("captcha_code", text: $answer)
            .focused($textFieldFocused)
            .textFieldStyle(.roundedBorder)
            .multilineTextAlignment(.center)
            .font(.body.monospaced())
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .keyboardType(.asciiCapable)
            .onSubmit(submit)
            .onAppear {
                textFieldFocused = true
            }
    }
}

extension View {
    func captchaPrompt(_ prompt: Binding<CaptchaPrompt?>) -> some View {
        modifier(CaptchaPromptViewModifier(captchaPrompt: prompt))
    }
}
