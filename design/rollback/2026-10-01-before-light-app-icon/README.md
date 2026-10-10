# Before light launcher icon — 2026-10-01

Original iOS AppIcon catalog and Android default density icons, copied before regeneration. Existing dark source remains at `apps/patient_app/assets/images/app_icon_source.png`.

For a targeted rollback, compare and restore this AppIcon.appiconset to the iOS Runner asset catalog and each mipmap density icon to Android res. Restore only launcher icon configuration in pubspec.yaml; do not overwrite unrelated splash or platform changes. At the time of this backup, the newly added Android mipmap-night icons contained identical copies of these originals. On 2026-10-02 they were regenerated from the new dark capsule painter. Restore only the intended dated assets; this backup is not the current icon specification. See [current architecture](../../../docs/ARCHITECTURE.md).
