package io.github.yildizib.mirrorline.voice;

final class Pcm {
    // Keep the transport clock running during mute. Never reuse speech from
    // the previous packet and never toggle the phone-wide microphone switch.
    static void fillPacket(byte[] frame,byte[] packet,boolean muted) {
        if(packet.length!=frame.length+1) throw new IllegalArgumentException("Paket boyutu");
        packet[0]=1;
        if(muted) java.util.Arrays.fill(packet,1,packet.length,(byte)0);
        else System.arraycopy(frame,0,packet,1,frame.length);
    }
    private Pcm() {}
    static void duplicateMono(byte[] mono, byte[] stereo) {
        if ((mono.length & 1)!=0 || stereo.length!=2*mono.length)
            throw new IllegalArgumentException("PCM çerçevesi geçersiz");
        for(int i=0,j=0;i<mono.length;i+=2,j+=4) {
            stereo[j]=stereo[j+2]=mono[i];
            stereo[j+1]=stereo[j+3]=mono[i+1];
        }
    }
}
