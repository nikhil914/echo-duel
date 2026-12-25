# Automatic upload to internal testing

The **Release** workflow uploads the signed bundle to the Google Play **internal testing** track at the end of the same job that builds it. Sign-in uses Workload Identity Federation, so no Google key is stored anywhere.

- Repo: `nikhil914/echo-duel`
- Package: `com.redbrickdev.echoduel`

## When it uploads

| Run | Upload |
| --- | --- |
| The run publishes a new GitHub release | Yes |
| Manual run on `main` with **Upload the bundle to Google Play internal testing** ticked | Yes, with or without a tag |
| Manual run with the box clear and no tag | No, it only builds |
| The GitHub release already exists | No, unless the box is ticked |
| No upload key in the secrets (debug build) | Never |
| Either variable below is empty | No, the run shows a warning |

Merging to `main` does not start a release.

## Every release needs a new version code

Play rejects a version code it has already received, even from a deleted or draft release.

1. Raise `config/version` in `project.godot`. `tools/build_release.sh` derives the bundle's code from it, so 1.8.1 becomes 10801 and 1.8.2 becomes 10802. The code in the **Android Play** preset is overwritten.
2. Set the version in the **Android** preset in `export_presets.cfg` and raise its own code by one. This is for the GitHub APK.
3. Add `docs/releases/v<version>.md` and merge.
4. Run **Release** on `main` with the tag `v<version>`.

## If the upload fails

The GitHub release is published before the upload, so it stays. Fix the cause, then run **Release** on `main` with the tag empty and the box ticked. That works while `main` still has the same version and Play has not received its code. Otherwise release a new version.

## Setup

### 1. Google Cloud

Run in Cloud Shell. Use the project ID, not the number.

```sh
PROJECT_ID=<project id>
POOL=<workload identity pool>
SA=<service account email>
REPO=nikhil914/echo-duel
gcloud config set project "$PROJECT_ID"
PROJECT_NUMBER=$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')
gcloud iam workload-identity-pools providers create-oidc echo-duel \
  --location=global --workload-identity-pool="$POOL" \
  --issuer-uri="https://token.actions.githubusercontent.com" \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
  --attribute-condition="assertion.repository=='$REPO'"
gcloud iam service-accounts add-iam-policy-binding "$SA" \
  --role=roles/iam.workloadIdentityUser \
  --member="principalSet://iam.googleapis.com/projects/$PROJECT_NUMBER/locations/global/workloadIdentityPools/$POOL/attribute.repository/$REPO"
gcloud iam workload-identity-pools providers list --workload-identity-pool="$POOL" --location=global --format='value(name)'
```

If this is the first app using the Google Cloud project, also run `gcloud services enable androidpublisher.googleapis.com iamcredentials.googleapis.com sts.googleapis.com`.

### 2. GitHub variables

Settings > Secrets and variables > Actions > **Variables**:

| Variable | Value |
| --- | --- |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | The full name ending in `/providers/echo-duel` from the last command |
| `PLAY_SERVICE_ACCOUNT` | The service account email |
| `PLAY_RELEASE_STATUS` | `draft`, only while the app has never been rolled out on any track. Delete it afterwards |

With `draft`, each upload waits in Play Console until it is rolled out by hand.

### 3. Play Console

- Users and permissions > the service account > App permissions > add Echo Duel and allow **Release apps to testing tracks**.
- One bundle signed with the [upload key](README.md#the-upload-key) must already have been uploaded by hand.

## Actions minutes

End the message of a commit that only touches workflows or docs with `[skip ci]`. Do not push a `v*` tag onto such a commit: GitHub skips the Release workflow for it too. Manual runs are not affected.
