#!/usr/bin/env bash
# =====================================================================
# SARS-CoV-2 whole-genome sequencing analysis
# Sample: ERR5743893    Reference: MN908947 (Wuhan-1)
#
# A record of the commands I ran, in order, cleaned up from my shell
# history (failed attempts, typos and repeated installs removed).
# It was NOT re-run as one script, so treat it as a log of what I did.
# Run the steps from the folder that holds the FASTQ and FASTA files
# (I used ~/Mapping). Shell: zsh on macOS. Environment: conda.
# =====================================================================


# ---------------------------------------------------------------------
# 0. SETUP: install the tools with conda (bioconda channel)
#    (I originally installed each tool when I first needed it)
# ---------------------------------------------------------------------
conda install -c bioconda -c conda-forge fastqc        # read quality reports
conda install -c bioconda -c conda-forge multiqc       # combines QC reports into one page
conda install -c bioconda -c conda-forge bwa           # aligner (BWA-MEM)

conda create -n samtools-env -c conda-forge -c bioconda samtools -y   # new environment with samtools
conda activate samtools-env                                           # use that environment from here on
conda install -c conda-forge -c bioconda freebayes -y                 # variant caller
conda install -c bioconda -c conda-forge bcftools -y                  # works with VCF files


# ---------------------------------------------------------------------
# 1. DOWNLOAD THE READS
# ---------------------------------------------------------------------
# Downloads sample ERR5743893 from SRA and splits the paired-end reads
# into ERR5743893_1.fastq and ERR5743893_2.fastq
fastq-dump --split-files ERR5743893


# ---------------------------------------------------------------------
# 2. READ QUALITY CONTROL
# ---------------------------------------------------------------------
# FastQC: one quality report (.html) per FASTQ file, saved in QC_Reports
fastqc ERR5743893_1.fastq ERR5743893_2.fastq --outdir QC_Reports

# MultiQC: merges the FastQC reports into multiqc_report.html
# (run inside QC_Reports, where the FastQC output is)
multiqc .


# ---------------------------------------------------------------------
# 3. REFERENCE GENOME
# ---------------------------------------------------------------------
# Downloaded manually in the browser as MN908947.fasta.zip, then unzipped
# into ~/Mapping (this step is not a recorded command).
unzip ~/Downloads/MN908947.fasta.zip -d ~/Mapping

# Build the BWA index (creates .amb .ann .bwt .pac .sa next to the FASTA).
# bwa mem needs these files.
bwa index MN908947.fasta

# Build the samtools index (creates MN908947.fasta.fai).
# freebayes and IGV need this file.
samtools faidx MN908947.fasta


# ---------------------------------------------------------------------
# 4. MAP READS TO THE REFERENCE
# ---------------------------------------------------------------------
# Align both read files to the reference; output is a SAM text file
bwa mem MN908947.fasta ERR5743893_1.fastq ERR5743893_2.fastq > ERR5743893.sam

# Convert SAM to BAM (compressed binary); -@ 20 = number of threads
samtools view -@ 20 -b ERR5743893.sam > ERR5743893.bam

# Sort reads by genome position (needed for indexing and variant calling)
samtools sort -@ 32 -o ERR5743893.sorted.bam ERR5743893.bam

# Index the sorted BAM (creates .bai); needed for IGV and freebayes
samtools index ERR5743893.sorted.bam


# ---------------------------------------------------------------------
# 5. CALL VARIANTS
# ---------------------------------------------------------------------
# freeBayes v1.3.10 with default settings. The defaults assume a diploid
# organism, but SARS-CoV-2 is haploid; this is why the raw output has
# genotypes like 0/0 and 1/1 and many QUAL = 0 records.
freebayes -f MN908947.fasta ERR5743893.sorted.bam > ERR5743893.vcf

# Compress the VCF (this REPLACES ERR5743893.vcf with ERR5743893.vcf.gz)
bgzip ERR5743893.vcf

# Index the compressed VCF (creates .tbi) so bcftools can read it
tabix -p vcf ERR5743893.vcf.gz


# ---------------------------------------------------------------------
# 6. FIRST LOOK AT THE RAW VARIANTS
# ---------------------------------------------------------------------
bcftools view -v snps -H ERR5743893.vcf.gz | wc -l        # count SNPs (-H = no header)
bcftools view -v indels -H ERR5743893.vcf.gz | wc -l      # count indels
bcftools stats ERR5743893.vcf.gz > variant_stats.txt      # summary: counts, ts/tv ratio
bcftools query -f '%CHROM\t%POS\t%REF\t%ALT\n' ERR5743893.vcf.gz | head -30   # first 30 calls

# Table of position, ref, alt, quality, depth, alt-read count, allele freq.
# This showed many records with QUAL = 0, so the raw set needed filtering.
bcftools query -f '%POS\t%REF\t%ALT\t%QUAL\t%INFO/DP\t%INFO/AO\t%INFO/AF\n' ERR5743893.vcf.gz


# ---------------------------------------------------------------------
# 7. MAPPING AND COVERAGE STATISTICS
# ---------------------------------------------------------------------
# Total reads, % mapped, % properly paired
samtools flagstat ERR5743893.sorted.bam > flagstat.txt

# % of genome covered, mean depth, mean base and mapping quality
samtools coverage ERR5743893.sorted.bam > coverage.txt


# ---------------------------------------------------------------------
# 8. FILTER THE VARIANTS
# ---------------------------------------------------------------------
# Keep calls with quality >= 20 and allele frequency >= 0.5.
# These thresholds are my own starting choice, not validated.
bcftools view -i 'QUAL>=20 && INFO/AF>=0.5' ERR5743893.vcf.gz -Oz -o ERR5743893.filtered.vcf.gz

# Check the result: record counts (SN lines) and transitions/transversions (TSTV line)
bcftools stats ERR5743893.filtered.vcf.gz | grep -E "^SN|^TSTV"


# ---------------------------------------------------------------------
# 9. FILES FOR GITHUB
# ---------------------------------------------------------------------
# Plain-text VCF (GitHub cannot display .vcf.gz)
bcftools view ERR5743893.filtered.vcf.gz -o ERR5743893.filtered.vcf

# Statistics for the filtered set
bcftools stats ERR5743893.filtered.vcf.gz > filtered_variant_stats.txt

# Readable table of the filtered variants: header line first, then the data rows
printf "POS\tREF\tALT\tQUAL\tDP\tAO\tAF\n" > filtered_variants.tsv
bcftools query -f '%POS\t%REF\t%ALT\t%QUAL\t%INFO/DP\t%INFO/AO\t%INFO/AF\n' ERR5743893.filtered.vcf.gz >> filtered_variants.tsv


# ---------------------------------------------------------------------
# 10. VISUAL CHECK (not a command)
# ---------------------------------------------------------------------
# In IGV: Genomes > Load Genome from File > MN908947.fasta,
# then File > Load from File > ERR5743893.sorted.bam and the VCF.
