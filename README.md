# Smithereen iOS app

<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/images/no-ai/dark-plain-no-ai-notice-transparent.png">
  <source media="(prefers-color-scheme: light)" srcset=".github/images/no-ai/plain-no-ai-notice-transparent.png">
  <img alt="Made by humans. No generative AI was used in the creation of this work." src=".github/images/no-ai/plain-no-ai-notice-transparent.png">
</picture>

### Building
1. Create the `DeveloperSettings.xcconfig` file in the project root and put the following
   there:
   ```
   DEVELOPMENT_TEAM=<your team ID>
   ORGANIZATION_IDENTIFIER=<your organization identifier>
   ```

   `DEVELOPMENT_TEAM` is a alphanumeric string that you can obtain by logging into
   [Apple Developer Center](https://developer.apple.com/account/) and navigating to
   **Membership Details**. Team ID is what you're looking for.

   `ORGANIZATION_IDENTIFIER` is any string in reverse DNS notation.
   Used for forming the app's bundle identifier, which should uniquely identify the app.

#### Producing an unsigned IPA for sideloading:
1. Run the following command:
   ```
   xcodebuild archive \
       -project Smithereen.xcodeproj \
       -scheme Smithereen \
       -archivePath Smithereen.xcarchive \
       -configuration Release \
       -skipMacroValidation \
       CODE_SIGN_IDENTITY="" \
       CODE_SIGNING_REQUIRED=NO \
     && ln -s Smithereen.xcarchive/Products/Applications Payload \
     && zip -r Smithereen.ipa Payload \
     && rm Payload
   ```
1. Congratulations, you have an IPA file that you can sideload.
