# SARS-CoV-2 whole-genome sequencing analysis (ERR5743893)

A workflow from raw Illumina reads to called variants for SARS-CoV-2
sample ERR5743893, aligned to the Wuhan-1 reference genome (MN908947). 
I built it as my first hands-on bioinformatics project while working 
through a bioinformatics for biologists course.

## Pipeline
1. Download reads from SRA (`fastq-dump`)
2. Read quality control (FastQC, MultiQC)
3. Index the reference (`bwa index`, `samtools faidx`)
4. Map reads (`bwa mem` 0.7.19), then convert, sort and index (samtools 1.25)
5. Call variants (freeBayes v1.3.10, default settings)
6. Filter variants (`bcftools` 1.21: QUAL >= 20 and AF >= 0.5)
7. Inspect the alignment in IGV

All commands are in [commands.sh](command.sh). It is a record of what I
ran, not a script I re-ran from start to finish.

## Results
| Metric | Value |
|---|---|
| Reads (paired) | 345,773 |
| Reads mapped | 84.23% |
| Properly paired | 82.77% |
| Genome covered | 90.71% |
| Mean depth | about 1,896x |
| Mean mapping quality | 59 |
| Raw variant records | 76 (75 SNPs, 1 indel), ts/tv 0.26 |
| After filtering | 24 SNPs, ts/tv 1.44 |

**Read quality:** [FILL IN: one sentence from the MultiQC report, e.g.
how per-base quality looked and whether adapters were found.]

![Coverage and reads across the genome](igv.png)

*IGV view of reads mapped to MN908947.3. Coverage is uneven and ends
before the 3' end of the genome.*

## Limitations
- About 9% of the genome has no coverage, so no variants can be called
  in those regions.
- freeBayes was run with default settings, which assume a diploid
  organism. SARS-CoV-2 is haploid, so the raw output contains
  diploid-style genotypes and many quality-0 records.
- The filter (QUAL >= 20, AF >= 0.5) is my own starting choice and is
  not validated.
- Three filtered calls (positions 4965, 21987 and 24775) have AF = 0.5.
  At position 21987 only about 19% of reads carry the change, so treat
  these as lower confidence.
- I have not assigned a lineage to this sample.

## What went wrong
The raw VCF looked like 76 variants, but many had QUAL = 0 and the
transition/transversion ratio was only 0.26, which points to noise.
After filtering, 24 SNPs remained and the ratio rose to 1.44.
[FILL IN: one more real problem, e.g. tools missing in the active
conda environment, or file paths and the zipped reference file.]

## Files
- `commands.sh`: all commands, in order
- `ERR5743893.vcf`, `ERR5743893.vcf.gz`: raw, unfiltered variant calls
- `ERR5743893.filtered.vcf`, `filtered_variants.tsv`: filtered calls
- `flagstat.txt`, `coverage.txt`, `variant_stats.txt`,
  `filtered_variant_stats.txt`: statistics
- `multiqc_report.html` and the FastQC `.html` files: download them and
  open in a browser
- `MN908947.fasta`: reference genome

Raw reads and BAM files are not included because of size. The reads can
be downloaded from SRA using accession ERR5743893.

Tools: bwa 0.7.19, samtools 1.25, bcftools 1.21, freeBayes v1.3.10,
FastQC and MultiQC (conda, bioconda channel).
