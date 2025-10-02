nextflow.enable.dsl=2

//def cram_ids = "/well/emberson/users/atu446/top_6_8.txt"
//def ids =[]

//new File(cram_ids).eachLine { line ->
  //  def input_path = [line, "/Data/WGS/data/CRAM/${line}.oqfe.cram", "/Data/WGS/data/CRAM/${line}.oqfe.crai"]
   // ids.add(input_path)
//}

//params.input = "/cbio/projects/013/custom-bam.ruth/selected/rest/*/*.bam"
//params.index =  "/cbio/projects/013/custom-bam.ruth/selected/rest/*/*.bam.bai"
params.reference_genome = "/hla-la/graphs/PRG_MHC_GRCh38_withIMGT"
graph_ch = Channel.fromPath(params.reference_genome)
params.outdir = "gs://hla-bucket/scratch"

process hla_typing {
    //container 'alexanderdilthey/hla-la-1.0.8-fast:latest'
    publishDir "${params.outdir}", mode: 'copy', overwrite: true
    tag "Performing HLA typing using HLA-LA"
    //label "medium"
    cache "lenient"
    
    input:
        tuple val(dataset), path(reads), path(index)

    output:
        path("output/${dataset}")

    errorStrategy 'ignore'  // Continue even if this process fails

    script:
        //out = "gs://hla-bucket/scratch"
        hla_perl_folder = "/hla-la/src"

        """
        #HLA typing script
        mkdir output
        ${hla_perl_folder}/HLA-LA.pl --BAM ${reads} --graph /hla-la/graphs/PRG_MHC_GRCh38_withIMGT --sampleID ${dataset} --workingDir output --maxThreads 10
        """
        
}

process createHpedFiles {
    tag "creating hped files"
    cache "lenient"

    input:
	tuple val(dataset), path(perfectGfile)

    output:
	path("${dataset}.ped")

    script:
        """
        #Extract column 3 
        cut -f 3 "${perfectGfile}/hla/R1_bestguess_G.txt" > ${dataset}.test
        #Transpose column to row
        tr "\\n" "\\t" < ${dataset}.test > ${dataset}.test1
        #remove 1st column
        cut -f 2- ${dataset}.test1 > ${dataset}.ped
        #add 0 for the first 4 columns
        for i in {1..4}; do sed -i "s/^/0\\t/" ${dataset}.ped ; done
        #add the sample name column twice
        for i in {1..2}; do sed -i "s/^/${dataset}\\t/" ${dataset}.ped ; done 
        #add population name to the end of the file
        sed -i "s/\$/\\tMCPS/" ${dataset}.ped
        """    

}

process concatenateHpedFiles{
    publishDir "${params.outdir}/hla_types", mode: 'copy', overwrite: true
    tag "concatenating hped files"
    cache "lenient"

    input:
	path ped_files

    output:
	path "MCPS.hped"

    script:
	"""
	cat *.ped | \
    sed '1 i FID\\tIID\\tPID\\tMID\\tSEX\\tPHENO\\tA.1\\tA.2\\tB.1\\tB.2\\tC.1\\tC.2\\tDQA1.1\\tDQA1.2\\tDQB1.1\\tDQB1.2\\tDRB1.1\\tDRB1.2\\tDPA1.1\\tDPA1.2\\tDPB1.1\\tDPB1.2\\tDRB3.1\\tDRB3.2\\tDRB4.1\\tDRB4.2\\tE.1\\tE.2\\tF.1\\tF.2\\tG.1\\tG.2\\tPop' > MCPS.hped
	"""
}    

process createCoverageTable {
    tag "creating coverage table"
    cache "lenient"

    input:
	tuple val(dataset), path(best_guess_folder)

    output:
	path("${best_guess_folder}.coverage")

    script:
        """
        #Extract column 3 
        cut -f 3,6 ${best_guess_folder}/hla/R1_bestguess_G.txt > ${dataset}.test
        #Transpose column to row
        tr "\\n" "\\t" < ${dataset}.test > ${dataset}.test1
        #remove 1st column
        cut -f 3- ${dataset}.test1 > ${dataset}.coverage
        #add the sample name column
        sed -i "s/^/${dataset}\\t/" ${dataset}.coverage
        """    

}

process concatenateCoverageFiles{
    publishDir "${params.outdir}/hla_types", mode: 'copy', overwrite: true
    tag "concatenating coverage files"
    cache "lenient"

    input:
	path coverage_files

    output:
	path "MCPS.coverage"

    script:
	"""
	cat *.coverage | \
    sed '1 i IID\\tA.1\\tcoverage\\tA.2\\tcoverage\\tB.1\\tcoverage\\tB.2\\tcoverage\\tC.1\\tcoverage\\tC.2\\tcoverage\\tDQA1.1\\tcoverage\\tDQA1.2\\tcoverage\\tDQB1.1\\tcoverage\\tDQB1.2\\tcoverage\\tDRB1.1\\tcoverage\\tDRB1.2\\tcoverage\\tDPA1.1\\tcoverage\\tDPA1.2\\tcoverage\\tDPB1.1\\tcoverage\\tDPB1.2\\tcoverage\\tDRB3.1\\tcoverage\\tDRB3.2\\tcoverage\\tDRB4.1\\tcoverage\\tDRB4.2\\tcoverage\\tE.1\\tcoverage\\tE.2\\tcoverage\\tF.1\\tcoverage\\tF.2\\tcoverage\\tG.1\\tcoverage\\tG.2\\tcoverage' > MCPS.coverage
	"""
}  

workflow{  

//Download files from DNA Nexus
//id = Channel.fromList(params.test)
//id.view()
//download_files(id)

//input_ch = download_files.out
//inp = input_ch.combine(graph_ch)
    //input_ch.view()
//out_ch = hla_typing(inp)

//--------------------------------------------------------------------------------------
   //BAM files 
    // input_ch = Channel.fromPath([params.input])
    //        .map{bam -> [file(bam).getSimpleName(), file(bam), file("${bam}.bai")]}
    //        .combine(graph_ch)
    // input_ch.view()

// ---------------------------------------------------------------------------------------
    // Type HLA alleles
    // CRAM files
    index_ch = Channel.fromPath([params.index])
        .map{bai -> [file(bai).getSimpleName(), file(bai)]}
    input_ch = Channel.fromPath([params.input])
        .map{bam -> [file(bam).getSimpleName(), file(bam)]}
        .combine(index_ch, by:0)
        //.combine(graph_ch)
    //input_ch.view()
    out_ch = hla_typing(input_ch)

//----------------------------------------------------------------------------------------
    // Create HLA ped files by removing ambigous G groups
    //ped_ch = out_ch
      //  .map{folder -> [file(folder).getSimpleName(), file(folder)]}
        // Remove ambigous files
    //amb_ch = removeAmbiguousGgroups(ped_ch)
    //amb_ch.view()
    //conc_ch = createHpedFiles(removeAmbiguousGgroups.out)
    //hped_files = conc_ch.collect()
    //concatenateHpedFiles(hped_files)

//----------------------------------------------------------------------------------------
    // Create HLA ped files 
    //ped_ch = out_ch
      //  .map{folder -> [file(folder).getSimpleName(), file(folder)]}
    //conc_ch = createHpedFiles(ped_ch)

    //Concatenate Hped Files
    //hped_files = conc_ch.collect()
    //concatenateHpedFiles(hped_files)

    // Create Coverage files
    // cov_ch = out_ch
      //  .map{folder -> [file(folder).getSimpleName(), file(folder)]}
    // conca_ch = createCoverageTable(cov_ch)

    // Concatenate coverage files
    // cov_files = conca_ch.collect()
    // concatenateCoverageFiles(cov_files)
}
