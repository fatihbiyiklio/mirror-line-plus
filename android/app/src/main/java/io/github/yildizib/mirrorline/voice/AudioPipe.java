package io.github.yildizib.mirrorline.voice;

import android.content.Context;
import android.media.*;
import android.os.*;
import java.io.*;
import java.util.concurrent.atomic.AtomicBoolean;

interface AudioPipe extends AutoCloseable {
    void read(byte[] b) throws Exception;
    void write(byte[] b) throws Exception;
    void close();

    static AudioFormat format(boolean input) {
        return new AudioFormat.Builder().setSampleRate(16000)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setChannelMask(input ? AudioFormat.CHANNEL_IN_MONO : AudioFormat.CHANNEL_OUT_MONO)
                .build();
    }

    class Hardware implements AudioPipe {
        AudioRecord input;
        AudioTrack output;
        final AtomicBoolean closed = new AtomicBoolean();

        void begin() throws IOException {
            if (input == null || input.getState() != AudioRecord.STATE_INITIALIZED)
                throw new IOException("Ses girişi hazırlanamadı");
            if (output == null || output.getState() != AudioTrack.STATE_INITIALIZED)
                throw new IOException("Ses çıkışı hazırlanamadı");
            output.play();
            input.startRecording();
            if (input.getRecordingState() != AudioRecord.RECORDSTATE_RECORDING
                    || output.getPlayState() != AudioTrack.PLAYSTATE_PLAYING)
                throw new IOException("Ses yolu başlamadı");
        }
        public void read(byte[] b) throws IOException {
            for (int n=0, idle=0; n<b.length;) {
                if (closed.get()) throw new EOFException();
                int got = input.read(b,n,b.length-n,AudioRecord.READ_BLOCKING);
                if(got==0 && idle++<10) {SystemClock.sleep(8);continue;}
                if (got<=0) throw new IOException("Ses alınamadı ("+got+")");
                n+=got;
            }
        }
        public void write(byte[] b) throws IOException {
            for (int n=0; n<b.length;) {
                if (closed.get()) throw new EOFException();
                int wrote = output.write(b,n,b.length-n,AudioTrack.WRITE_BLOCKING);
                if (wrote<=0) throw new IOException("Ses gönderilemedi ("+wrote+")");
                n+=wrote;
            }
        }
        public void close() {
            if (!closed.compareAndSet(false,true)) return;
            if (input!=null) {
                try { input.stop(); } catch (Exception ignored) {}
                try { input.release(); } catch (Exception ignored) {}
            }
            if (output!=null) {
                try { output.stop(); } catch (Exception ignored) {}
                try { output.release(); } catch (Exception ignored) {}
            }
        }
    }

    final class Handset extends Hardware {
        final AudioManager audio;
        private boolean device(boolean loud) {
            if(closed.get())return false;
            int target=loud?AudioDeviceInfo.TYPE_BUILTIN_SPEAKER:AudioDeviceInfo.TYPE_BUILTIN_EARPIECE;
            for(AudioDeviceInfo d:audio.getAvailableCommunicationDevices())
                if(d.getType()==target)return audio.setCommunicationDevice(d);
            return false;
        }
        boolean speaker(boolean on) {
            try {return device(on);}catch(RuntimeException e){return false;}
        }
        boolean speakerActive() {
            AudioDeviceInfo device=audio.getCommunicationDevice();
            return device!=null && device.getType()==AudioDeviceInfo.TYPE_BUILTIN_SPEAKER;
        }
        Handset(Context c) throws Exception {
            audio = c.getSystemService(AudioManager.class);
            if (audio.getMode()!=AudioManager.MODE_NORMAL)
                throw new IOException("Diğer sesli görüşmeyi önce kapat.");
            try {
                audio.setMode(AudioManager.MODE_IN_COMMUNICATION);
                if(!device(false))throw new IOException("Ahize seçilemedi.");
                input = new AudioRecord.Builder().setAudioSource(MediaRecorder.AudioSource.VOICE_COMMUNICATION)
                        .setAudioFormat(AudioPipe.format(true))
                        .setBufferSizeInBytes(Math.max(Link.FRAME*6, AudioRecord.getMinBufferSize(
                                16000,AudioFormat.CHANNEL_IN_MONO,AudioFormat.ENCODING_PCM_16BIT))).build();
                output = new AudioTrack.Builder().setAudioAttributes(new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                        .setAudioFormat(AudioPipe.format(false))
                        .setBufferSizeInBytes(Math.max(Link.FRAME*4,AudioTrack.getMinBufferSize(
                                16000,AudioFormat.CHANNEL_OUT_MONO,AudioFormat.ENCODING_PCM_16BIT))).build();
                begin();
            } catch (Exception e) { close(); throw e; }
        }
        @Override public void close() {
            super.close();
            try { audio.clearCommunicationDevice(); } catch (Exception ignored) {}
            try { audio.setMode(AudioManager.MODE_NORMAL); } catch (Exception ignored) {}
        }
    }
    final class Remote implements AudioPipe {
        final IBinder service;
        Remote(IBinder service,boolean exclusive) throws Exception {
            this.service = service;
            try { transact(service,exclusive?CallService.OPEN:CallService.OPEN_SHARED,null); }
            catch (Exception e) { close(); throw e; }
        }
        static void transact(IBinder service,int op,byte[] data) throws Exception {
            Parcel req = Parcel.obtain(), res = Parcel.obtain();
            try {
                req.writeInterfaceToken(CallService.NAME);
                if (op==CallService.WRITE) req.writeByteArray(data);
                if (!service.transact(op,req,res,0)) throw new IOException("Shizuku işlemi reddetti");
                res.readException();
                String error = res.readString();
                if (error!=null) throw new IOException(error);
                if (op==CallService.READ) res.readByteArray(data);
            } finally { req.recycle(); res.recycle(); }
        }
        public void read(byte[] b) throws Exception { transact(service,CallService.READ,b); }
        public void write(byte[] b) throws Exception { transact(service,CallService.WRITE,b); }
        public void close() {
            try { transact(service,CallService.CLOSE,null); } catch (Exception ignored) {}
        }
    }
}
