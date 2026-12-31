# Planning ranges
|Component|Compressed decimal MB|
|---|---:|
|Bengali|35.80|
|English-capable|33.40|
|Shared VAD|1.94|
|Total|71.14|

Assume 15–30 MB additional device-specific payload for a planning range of 86.14–101.14 MB. Japanese is excluded. App Bundle downloads, native ABIs and extraction affect actual bytes. Measure a device install, cache after language switches, temporary staging space and PSS separately. One second of 16 kHz mono PCM16 is 32,000 bytes, Float32 is 64,000 bytes. Use a bounded queue.

|Stage|Estimated hours|
|---|---:|
|M0 feasibility|20–40|
|M1 setup and disclosure|12–20|
|M2 bundled ASR and capture|16–32|
|M3 overlay and input safety|20–36|
|M4 devices and policy review|16–32|
|Total|84–160|

These are speculative single-developer estimates assuming M0 passes. At 4 productive hours/day allow 21–40 working days, or 26–48 after 20% contingency and rounding. At an illustrative 500 BDT/hour the unbuffered time value is 42,000–80,000 BDT. No per-utterance cloud inference bill. Hardware, developer accounts, store approval time, support, distribution and a redesign after a failed feasibility gate are excluded. Run python3 estimate.py --hours 4 --rate 500 --extra 20 to change assumptions.
