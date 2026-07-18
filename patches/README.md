# Patch Series

`0001-heltec-v4-sen0463.patch` is a source-only patch against MeshCore commit
`219812b9f136744c3478908e9487afd0d6031b53`.

It contains the Heltec V4/SEN0463 implementation, telemetry integration,
authenticated telemetry access, and environment telemetry channel isolation.
The project README and bootstrap tooling are intentionally not part of the
patch: they belong to this overlay repository, not to upstream MeshCore.

Regenerate the patch after rebasing the customization onto a new upstream base:

```bash
git diff --binary <upstream-base> -- \
  examples/simple_sensor/SensorMesh.cpp \
  examples/simple_sensor/SensorMesh.h \
  examples/simple_sensor/main.cpp \
  src/helpers/sensors/EnvironmentSensorManager.cpp \
  src/helpers/sensors/EnvironmentSensorManager.h \
  > patches/0001-heltec-v4-sen0463.patch
```
