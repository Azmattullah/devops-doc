# Linux Tutorial: .gz (GZIP Compression)

**First, let's clarify something:** .archive.gz is a GZIP-compressed file. Unlike .tar.gz, it does not necessarily contain multiple files or directories. The .gz format typically compresses a single file.

## 1. Install GZIP
```
# Check:
gzip --version

# Install for ubuntu
sudo apt install gzip
```

## 2. Compress a file
```
# Syntax:
gzip filename

# Example:
gzip access.log

# Before compression:
access.log

# After compression:
access.log.gz
```

## 3. Decompress a .gz file
```
# To extract a .gz file:
gunzip access.log.gz

# Output: 
access.log

# Alternatively:
gzip -d access.log.gz
```


## 4. (IMP) Keep the original file after compression
By default, GZIP removes the original file.

If you want to preserve it:
```
gzip -k access.log
```
Output:

```
access.log
access.log.gz
```
The original file remains available.


## 5. View compressed file contents without extracting

```
# Suppose you have:
application.log.gz

# You can read its contents directly:
zcat application.log.gz

# Other useful commands:
zless application.log.gz
zmore application.log.gz
```

These are particularly useful when working with compressed Linux logs.

## 6. Check compression ratio and file details
use:
```
gzip -l application.log.gz
```

Example output:
```
compressed  uncompressed  ratio  uncompressed_name
102400       1048576       90.2%  application.log
```

## 7. Control compression level
GZIP supports different compression levels.

```
Command	Description
gzip -1 file	Fastest compression
gzip -2 file	Fast compression
gzip -5 file	Balanced compression
gzip -6 file	Default compression
gzip -9 file	Maximum compression effort
```

Example:
```
gzip -9 application.log
```

## Important GZIP commands cheat sheet

```
Task	                Command
Compress	            gzip file
Decompress	            gunzip file.gz
Decompress alternative	gzip -d file.gz
Keep original	        gzip -k file
Maximum compression	    gzip -9 file
Fast compression	    gzip -1 file
View contents	        zcat file.gz
Read page by page	    zless file.gz
Search text	            zgrep "ERROR" file.gz
Test file integrity	    gzip -t file.gz
Check compression details	gzip -l file.gz

```
