#Have a service account set up - mine is 'nextflow-batch-service@pumas-hla-alleles.iam.gserviceaccount.com'

#Ensure you have all roles set
#Click "Add Another Role" and assign the following roles:
#Service Account User (roles/iam.serviceAccountUser)
#Batch Jobs Editor (roles/batch.jobsEditor)
#Logging Viewer (roles/logging.viewer)
#Storage Admin (roles/storage.admin)

#login
gcloud auth application-default login
#enable APIs
gcloud services enable batch.googleapis.com compute.googleapis.com logging.googleapis.com storage.googleapis.com
#export json file
export GOOGLE_APPLICATION_CREDENTIALS="/Users/rnanjala_admin/hla_typing_using_HLA-LA/pumas-hla-alleles-577b9682200a.json"

#create a storage bucket
gcloud storage buckets create gs://rnaseq-pipeline-bbckt   
#On the nextflow.config file add
workDir = 'gs://rnaseq-pipeline-bbckt/scratch'

#Pipeline wasn't running 
../../../nextflow run nextflow-io/rnaseq-nf -c nextflow.config

#debugging steps
#list running jobs
gcloud batch jobs list --location=us-central1
#check if job is running
gcloud batch jobs describe projects/pumas-hla-alleles/locations/us-central1/jobs/nf-9573feec-1742408705263 --location=us-central1
#check the network
gcloud compute networks list --project=pumas-hla-alleles
#Default is absent so add it
gcloud compute networks create default --subnet-mode=auto --project=pumas-hla-alleles
gcloud compute firewall-rules create allow-all-internal --network=default --allow=tcp,udp,icmp --source-ranges=10.128.0.0/9
gcloud compute firewall-rules create allow-ssh-rdp-icmp --network=default --allow=tcp:22,tcp:3389,icmp --source-ranges=0.0.0.0/0


#finally run
../nextflow run main.nf -c nextflow.config \
--input "gs://bd2_broad_nygc_wgs/BD2_Broad_NYGC_WGS_AAU/BDWGS_15650_B01_GRM_WGS.20240724/GermlineWGS-2.8.8/AAP12947580/AAP12947580-L1-FTDU682.final.cram" \
--index "gs://bd2_broad_nygc_wgs/BD2_Broad_NYGC_WGS_AAU/BDWGS_15650_B01_GRM_WGS.20240724/GermlineWGS-2.8.8/AAP12947580/AAP12947580-L1-FTDU682.final.cram.crai" \
-profile docker -resume 