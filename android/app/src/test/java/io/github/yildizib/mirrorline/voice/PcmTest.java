package io.github.yildizib.mirrorline.voice;

import java.util.Arrays;

/** Host-side test using synthetic samples only. Run with javac and java. */
public final class PcmTest {
    public static void main(String[] args) {
        byte[] frame = new byte[640];
        byte[] packet = new byte[641];
        for(int i=0;i<frame.length;i++) frame[i]=(byte)(i+1);
        for(boolean mute:new boolean[] {false,true,true,false}) {
            Pcm.fillPacket(frame,packet,mute);
            if(packet[0]!=1)throw new AssertionError("Frame header");
            byte[] samples=Arrays.copyOfRange(packet,1,641);
            if(!Arrays.equals(samples, mute?new byte[640]:frame))
                throw new AssertionError("Unmuted or stale data");
        }
        try {
            Pcm.fillPacket(frame,new byte[640],true);
            throw new AssertionError("Unexpected size accepted");
        } catch(IllegalArgumentException expected) {}
        byte[] stereo=new byte[frame.length*2];
        Pcm.duplicateMono(frame,stereo);
        for(int i=0,j=0;i<frame.length;i+=2,j+=4) {
            if(stereo[j]!=frame[i] || stereo[j+1]!=frame[i+1]
                    || stereo[j+2]!=frame[i] || stereo[j+3]!=frame[i+1])
                throw new AssertionError("Incorrect duplicated PCM channels");
        }
        System.out.println("PCM mute, unmute, size and stereo uplink validation passed");
    }
}
