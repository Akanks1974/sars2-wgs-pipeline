# Read quality control: FastQC and MultiQC

**Input:** `ERR5743893_1.fastq` and `ERR5743893_2.fastq` (paired-end, SRA,
`fastq-dump --split-files`). **Tools:** FastQC 0.13.0, aggregated with
MultiQC. The interactive report is `multiqc_report.html`. Download it and
open it locally, because GitHub does not render HTML.

## Summary
- Base quality is high and adapter content is negligible in both files.
- Five FastQC modules warn or fail: per-base sequence content, GC content,
  length distribution, duplication and overrepresented sequences. All of
  them trace back to one property of the data: a small set of sequences
  accounts for most reads.
- That pattern is expected for a 29.9 kb genome sequenced to high depth and
  is consistent with an amplicon-based library, which I have not confirmed.
- Consequences for the pipeline: no adapter or quality trimming, no
  duplicate removal, and no primer clipping (see the last two sections).

## Module status (green = pass, orange = warn, red = fail)
| Module | R1 | R2 |
|---|---|---|
| Basic statistics | pass | pass |
| Per-base sequence quality | pass | pass |
| Per-sequence quality scores | pass | pass |
| Per-base sequence content | warn | fail |
| Per-sequence GC content | fail | warn |
| Per-base N content | pass | pass |
| Sequence length distribution | warn | warn |
| Sequence duplication levels | fail | fail |
| Overrepresented sequences | fail | fail |
| Adapter content | pass | pass |

![Adapter content and FastQC status checks](qc_status_checks.png)

## General statistics
![General statistics](qc_general_stats.png)

| | R1 | R2 |
|---|---|---|
| Reads | about 0.2 M | about 0.2 M |
| Estimated duplicates | 95.3% | 94.1% |
| Mean GC | 39.0% | 39.0% |
| Median read length | 221 bp | 201 bp |

Mean GC is close to the roughly 38% expected for SARS-CoV-2, which argues
against substantial non-viral material. The duplication figure is
explained below.

## Base quality
![Per-base quality](qc_base_quality.png)
![Per-sequence quality](qc_per_sequence_quality.png)

Mean Phred quality stays between about 32 and 37 at every position, inside
FastQC's green zone. One file dips to about 33 between roughly 150 and 195
bp and then recovers. Per-read mean quality peaks near Phred 36, with
almost no reads below about 28. Quality trimming is not warranted.

## Per-base sequence content (R1 warn, R2 fail)
![Per-base sequence content](qc_per_base_content.png)

FastQC fails this module when A/T or G/C proportions differ by more than
20% at any position. In a randomly fragmented library the heatmap is
nearly uniform. Here it shows blocky, position-specific base composition
along the whole read, which means many reads begin with the same sequence.
The heatmap for R2 ends at about 200 bp, matching its median length.

## Per-sequence GC content (R1 fail, R2 warn)
![Per-sequence GC content](qc_gc_content.png)

The distribution is bimodal in both files, with peaks at roughly 38 to 41%
and 47%, and the two files differ in peak height. FastQC compares this
with a single normal curve, so a few abundant sequences with distinct GC
content produce the flag. This is a consequence of the duplication, not an
independent problem.

## Sequence length distribution (warn in both)
![Sequence length distribution](qc_length_distribution.png)

Reads concentrate at about 200 bp and about 221 bp, matching the R2 and R1
medians, with a minor tail of shorter reads (roughly 35 to 60 bp) that
triggers the warning. Non-uniform lengths in a deposited FASTQ can result
from trimming before upload. I have not verified this, and I did not
determine which file carries the short reads.

## Sequence duplication levels (fail in both)
![Sequence duplication levels](qc_duplication.png)

FastQC fails this module when more than 50% of reads are non-unique. Here
almost nothing occurs 1 to 9 times. About 47% of each library falls in the
">1k copies" bin, roughly 18% in ">5k" and roughly 16% in ">500". FastQC
estimates this from the first 100,000 reads of each file, comparing the
first 50 bp.

A 29,903 bp genome offers at most about 60,000 distinct (position, strand)
read starts. With about 0.2 M reads per file, random fragmentation would
give a few copies per sequence on average, not thousands. Thousands of
copies means read starts are concentrated at a limited set of positions,
as in amplicon sequencing. FastQC cannot separate such design-driven
duplication from PCR duplication, and the data carry no UMIs.

## Overrepresented sequences (fail in both)
![Overrepresented sequences by sample](qc_overrepresented_summary.png)
![Top 20 overrepresented sequences](qc_overrepresented_top20.png)

FastQC fails this module when any sequence exceeds 1% of reads. About 88%
(R1) and 86% (R2) of reads belong to overrepresented sequences, and the
most abundant single sequence is about 4.7% of its file. The top 20 are
each 50 bp (FastQC truncates before counting) and range from 9,352 to
2,212 occurrences. Each appears in only one file's report, as expected
for the opposite ends of the same fragments. I did not map or BLAST them.

## Adapter content (pass in both)
Adapter contamination is below 0.1% for every adapter in FastQC's built-in
list (12 sample-adapter combinations hidden from the plot, shown in the
status image above). Adapter trimming was not needed.

## Consequences for the pipeline
- **No trimming.** Quality is high and adapters are absent.
- **No duplicate removal.** About 95% of reads are flagged as duplicates.
  Removing them would discard most of the data and flatten coverage. No
  duplicate flags were set (`samtools flagstat` reports 0 duplicates), so
  every read was available to freeBayes, which ignores flagged duplicates
  by default.
- **No primer clipping.** If the library is amplicon-based, primer-derived
  bases remain at read ends. They can mask true variants at primer-binding
  sites and bias allele frequencies there. Primer trimming with the scheme's
  primer coordinates (for example with iVar) was not done, so calls near
  amplicon boundaries should be treated with caution.

## Not verified
- The library type (check the run metadata for ERR5743893 in ENA or SRA).
- Whether the overrepresented sequences map to MN908947.
- Which file carries the short reads in the length distribution.
- Whether the differing read lengths come from pre-deposit processing.

## Reproduce
Run `fastqc ERR5743893_1.fastq ERR5743893_2.fastq --outdir QC_Reports`,
then `multiqc .` inside `QC_Reports`. Both commands are in
`commands.sh`.

MultiQC: Summarize analysis results for multiple tools and samples in a single report
Philip Ewels, Måns Magnusson, Sverker Lundin and Max Käller
Bioinformatics (2016)
doi: 10.1093/bioinformatics/btw354
PMID: 27312411
MultiQC is developed by Seqera.
