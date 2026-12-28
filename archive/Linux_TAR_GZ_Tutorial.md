# Complete Linux Tutorial: .tar.gz


### 1. Create a .tar.gz archive

```
tar -czvf myproject.tar.gz myproject/
```

**Explanation:**
    c → Create archive.
    z → Compress using GZIP.
    v → Display files being processed.
    f → Specify archive filename.

Output: **myproject.tar.gz**

---

### 2. Extract a .tar.gz archive

This extracts the contents into the current directory.
```
tar -xzvf myproject.tar.gz
```
To extract into a specific directory:
```
tar -xzvf myproject.tar.gz -C /opt/
```

---

### 3. List contents without extracting
```
tar -tzvf myproject.tar.gz
```
---

### 4. Compress multiple files

You can compress multiple individual files:
```
tar -czvf backup.tar.gz file1.txt file2.txt file3.txt
```

You can also include directories:
```
tar -czvf backup.tar.gz file1.txt myproject/ logs/
```
---

### 5. Exclude files while compressing
Suppose you want to archive a project but exclude its logs directory use:
```
tar -czvf project.tar.gz myproject/ --exclude="myproject/logs"
```
Exclude all .log files:

```
tar -czvf project.tar.gz myproject/ --exclude="*.log"
```
Exclude multiple directories:
```
tar -czvf project.tar.gz myproject/ \
  --exclude="myproject/logs" \
  --exclude="myproject/node_modules"
```
---
