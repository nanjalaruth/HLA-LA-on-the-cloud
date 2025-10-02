#login
../google-cloud-sdk/bin/gcloud auth login  
../google-cloud-sdk/bin/gcloud auth application-default login

#set config
../google-cloud-sdk/bin/gcloud config set project pumas-hla-alleles

#enable services
../google-cloud-sdk/bin/gcloud services list --enabled --project=pumas-hla-alleles

#enable apis
./google-cloud-sdk/bin/gcloud services enable batch.googleapis.com compute.googleapis.com logging.googleapis.com --project=pumas-hla-alleles

#transfer data
gcloud storage cp -r gs://bd2_broad_nygc_wgs/BD2_Broad_NYGC_WGS_AAU/BDWGS_15650_B01_GRM_WGS.20240724/GermlineWGS-2.8.8/AAP12947580/AAP12947580-L1-FTDU682.final.cram /Users/rnanjala_admin/hla_typing_using_HLA-LA

#get iam policy
../google-cloud-sdk/bin/gcloud projects add-iam-policy-binding pumas-hla-alleles \
 --member="user:ruthnanjala97@gmail.com" \
--role="roles/batch.jobsUser"

