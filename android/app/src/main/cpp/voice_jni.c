// Thin binding between TinyAsr.kt and tinyasr.h. Text crosses as UTF-8 bytes.
// Nothing is logged here: the strings hold what the user said.
#define _GNU_SOURCE
#include <jni.h>
#include <sched.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "tinyasr.h"

#define FN(name) JNIEXPORT JNICALL Java_com_example_keyboard_speech_TinyAsr_##name

static void throw_error(JNIEnv *env, const char *message) {
    (*env)->ThrowNew(env, (*env)->FindClass(env, "java/lang/IllegalStateException"), message);
}

static jbyteArray to_bytes(JNIEnv *env, const char *text) {
    if (text == NULL) return NULL;
    jsize n = (jsize)strlen(text);
    jbyteArray out = (*env)->NewByteArray(env, n);
    if (out != NULL) (*env)->SetByteArrayRegion(env, out, 0, n, (const jbyte *)text);
    return out;
}

// From the notes in tinyasr.h: keep the calling thread on the phone's fastest cores.
static int pin_to_big_cores(void) {
    int cap[CPU_SETSIZE], n = 0, max = 0, big = 0;
    for (; n < CPU_SETSIZE; n++) {
        char path[64];
        snprintf(path, sizeof path, "/sys/devices/system/cpu/cpu%d/cpu_capacity", n);
        FILE *f = fopen(path, "r");
        if (f == NULL) break;
        if (fscanf(f, "%d", &cap[n]) != 1) cap[n] = 0;
        fclose(f);
        if (cap[n] > max) max = cap[n];
    }
    cpu_set_t set;
    CPU_ZERO(&set);
    for (int i = 0; i < n; i++) {
        if (max > 0 && cap[i] * 10 >= max * 9) {
            CPU_SET(i, &set);
            big++;
        }
    }
    if (big > 0) sched_setaffinity(0, sizeof set, &set);
    return big;
}

jint FN(version)(JNIEnv *env, jobject self) {
    (void)env; (void)self;
    return (jint)tinyasr_version();
}

jlong FN(load)(JNIEnv *env, jobject self, jstring asr, jstring vad) {
    (void)self;
    char err[512] = "";
    const char *asr_path = (*env)->GetStringUTFChars(env, asr, NULL);
    const char *vad_path = (*env)->GetStringUTFChars(env, vad, NULL);
    tinyasr_models *m = tinyasr_load_file(asr_path, vad_path, err, sizeof err);
    (*env)->ReleaseStringUTFChars(env, asr, asr_path);
    (*env)->ReleaseStringUTFChars(env, vad, vad_path);
    if (m == NULL) {
        throw_error(env, err);
        return 0;
    }
    int big = pin_to_big_cores();
    tinyasr_set_threads(m, big > 0 ? (uint32_t)(big > 4 ? 4 : big) : 1);
    return (jlong)(intptr_t)m;
}

void FN(freeModel)(JNIEnv *env, jobject self, jlong model) {
    (void)env; (void)self;
    tinyasr_free((tinyasr_models *)(intptr_t)model);
}

jlong FN(open)(JNIEnv *env, jobject self, jlong model, jstring lang) {
    (void)self;
    char err[512] = "";
    const char *code = (*env)->GetStringUTFChars(env, lang, NULL);
    tinyasr_session *s =
        tinyasr_session_new((const tinyasr_models *)(intptr_t)model, code, NULL, 0, 0, err, sizeof err);
    (*env)->ReleaseStringUTFChars(env, lang, code);
    if (s == NULL) throw_error(env, err);
    return (jlong)(intptr_t)s;
}

jbyteArray FN(push)(JNIEnv *env, jobject self, jlong session, jfloatArray pcm, jint count) {
    (void)self;
    jfloat *samples = (*env)->GetFloatArrayElements(env, pcm, NULL);
    if (samples == NULL) return NULL;
    const char *events = tinyasr_session_push((tinyasr_session *)(intptr_t)session, samples, (size_t)count);
    (*env)->ReleaseFloatArrayElements(env, pcm, samples, JNI_ABORT);
    return to_bytes(env, events);
}

jbyteArray FN(finish)(JNIEnv *env, jobject self, jlong session) {
    (void)self;
    return to_bytes(env, tinyasr_session_finish((tinyasr_session *)(intptr_t)session));
}

void FN(close)(JNIEnv *env, jobject self, jlong session) {
    (void)env; (void)self;
    tinyasr_session_free((tinyasr_session *)(intptr_t)session);
}
