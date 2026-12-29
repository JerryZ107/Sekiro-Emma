using System;
using System.IO;
using System.Security.Cryptography;

// Build-time edit of the original root samples. Do not resample the pose tracks.
public static class Arc3068 {
    const int Root = 32 + 47824, Start = 14, End = 27;
    const double Turn = 170.0 * Math.PI / 180.0;

    static double Read(byte[] clip, int frame, int axis) {
        return BitConverter.ToSingle(clip,Root+16*frame+axis);
    }
    static void Put(byte[] clip,int frame,int axis,double value) {
        Buffer.BlockCopy(BitConverter.GetBytes((float)value),0,clip,Root+16*frame+axis,4);
    }

    public static byte[] Build(byte[] clip) {
        using (var sha=SHA256.Create()) {
            if (BitConverter.ToString(sha.ComputeHash(clip)).Replace("-","") !=
                "AC1163224F6397BD4CC9A37530DB69058F32BD7AB4EBF6FB396ABBB13F73DB2B")
                throw new InvalidDataException("Unexpected source animation 3068");
        }
        var output=(byte[])clip.Clone();
        var length=new double[End+1];
        for(int i=Start;i<=End;i++) {
            double dx=Read(clip,i,0)-Read(clip,i-1,0), dz=Read(clip,i,8)-Read(clip,i-1,8);
            length[i]=Math.Sqrt(dx*dx+dz*dz);
        }
        // Solve for the radius using chord lengths, preserving each frame's travel.
        double lo=0,hi=10;
        for(int iteration=0;iteration<48;iteration++) {
            double r=(lo+hi)/2, sum=0;
            for(int i=Start+1;i<=End;i++) sum+=2*Math.Asin(Math.Min(1,length[i]/(2*r)));
            if(sum>Turn) lo=r; else hi=r;
        }
        double x=Read(clip,Start,0), z=Read(clip,Start,8);
        double tx=(x-Read(clip,Start-1,0))/length[Start];
        double tz=(z-Read(clip,Start-1,8))/length[Start];
        double angle=0;
        for(int i=Start+1;i<=End;i++) {
            angle+=2*Math.Asin(length[i]/(2*hi));
            double along=hi*Math.Sin(angle), inward=hi*(1-Math.Cos(angle));
            Put(output,i,0,x+tx*along-tz*inward);
            Put(output,i,8,z+tz*along+tx*inward);
        }
        // Translate recovery by the endpoint difference to avoid a snap.
        foreach(int axis in new[]{0,8}) {
            double shift=Read(output,End,axis)-Read(clip,End,axis);
            for(int i=End+1;i<95;i++) Put(output,i,axis,Read(clip,i,axis)+shift);
        }
        return output;
    }
}
