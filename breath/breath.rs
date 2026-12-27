use havok_formats::{Compendium,Tagfile,animation::{container,Tracks,replace_animation},spline::{SplineAnimation,Absent}};
use std::fs::{read,write};
fn main()->Result<(),Box<dyn std::error::Error>>{
 let c=Compendium::read(&read("c7400.compendium")?)?;
 let orig=read("3040.hkx")?;
 let tag=Tagfile::read(&orig,Some(&c))?;
 let clip=container(&tag)?;
 let sk=container(&Tagfile::read(&read("skeleton.hkx")?,Some(&c))?)?;
 let s=&sk.skeletons[0];let a=&clip.animations[0];
 let mut new=a.clone();
 if let Tracks::Spline(t)=&mut new.tracks {
 println!("{} {} {} {}",t.num_frames,t.frame_duration,t.block_duration,t.block_inverse_duration);
 let scale=a.duration/2.;t.frame_duration/=scale;t.block_duration/=scale;t.block_inverse_duration*=scale;
 } else {panic!()}
 new.duration=2.;
 let mut raw=replace_animation(&tag,0,&new)?.write()?;
 assert_eq!(raw.len(),orig.len());
 assert_eq!(&raw[51808..51812],&a.duration.to_le_bytes());
 raw[51808..51812].copy_from_slice(&2f32.to_le_bytes());
 new.extracted_motion.as_mut().unwrap().duration=2.;
 let parsed=container(&Tagfile::read(&raw,Some(&c))?)?;
 assert_eq!(parsed.animations[0],new);
 let old=SplineAnimation::parse(a)?;let ret=SplineAnimation::parse(&parsed.animations[0])?;
 let mut maxerr=0f32;
 for i in 0..=120{
 let t=i as f32/120.;
 let p=old.pose_at(t*a.duration,&clip.bindings[0],s,Absent::REFERENCE)?;
 let q=ret.pose_at(t*2.,&clip.bindings[0],s,Absent::REFERENCE)?;
 for (x,y) in p.iter().zip(q){for (l,r) in x.rotation.iter().chain(&x.translation).zip(y.rotation.iter().chain(&y.translation)){maxerr=maxerr.max((l-r).abs())}}
 }
 println!("maxerr={}",maxerr);assert!(maxerr<0.001);write("breath.hkx",raw)?;Ok(())
}

