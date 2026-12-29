# Git Tags – Complete Guide
In Git, a tag is a label that points to a specific commit in your repository's history. Think of a tag as a bookmark. It helps you remember an important point in your project's development.

**For example:** `v1.0.0 – First stable release.`

## 1. Why do we need Git tags?

Imagine you are developing an application. Your Git history looks something like this:

```
A ---- B ---- C ---- D ---- E
               |
             v1.0.0
```

Here:
* A, B, C, D, E are commits.
* v1.0.0 is a tag pointing to commit C.

This means commit C represents version 1.0.0 of your application. Even if you make hundreds of commits after C, the tag still points to C.

**Important:** A tag is different from a branch.

## 2. Types of Git tags

Git provides two main types of tags.

### A. Lightweight tag

A lightweight tag is simply a name pointing to a commit.

```
git tag v1.0.0          # This creates a tag for your current commit (HEAD).

# Another example:
git tag release-1       # Lightweight tags are simple bookmarks.
```

### B. Annotated tag

An annotated tag stores additional information, such as:

* Tag name
* Tag creator
* Date
* Tag message
* Tag object information

```
git tag -a v1.0.0 -m "First production release"
```

Here:
* -a means annotated tag.
* v1.0.0 is the tag name.
* -m specifies the message.

## 3. How to list all tags

**To see all tags:** `git tag`

**To search for tags matching a pattern:** `git tag -l "v1.*"`

## 4. How to create a tag for an older commit

Suppose you want to tag a particular commit instead of the latest commit.

First, check your commit history:
```
git log --oneline
```
Example:
```
abc1234 Add payment functionality
def5678 Fix login issue
ghi9012 Initial project setup
```
Now create a tag for def5678:
```
git tag -a v1.0.0 def5678 -m "First release"
```
Your tag now points to that specific commit.

## 5. How to see tag details

For an annotated tag:
```
git show v1.0.0
```
It displays:
* Tag information
* Tag message
* Commit information
* Commit changes

## 6. How to push tags to GitHub

This is very important.

When you execute:
```
git push origin main
```
Git pushes your branch, but it does not automatically push all your local tags.

To push a particular tag:
```
git push origin v1.0.0
```
To push all tags:
```
git push origin --tags
```
Now your tags will be available in the remote repository.


## 7. How to delete a tag
**Delete a local tag**
```
git tag -d v1.0.0
```
**Delete a remote tag**
```
git push origin --delete v1.0.0
```
Remember:
* The first command deletes your local tag.
* The second command deletes the remote tag.

## 8. How to checkout a tag

Suppose you want to see your application exactly as it was in version 1.0.0.

Execute:
```
git checkout v1.0.0
```
This puts you in a detached HEAD state.

What does that mean?

You are viewing a specific commit rather than working on a branch.

If you want to start making changes from that version, create a branch:
```
git checkout -b hotfix-1.0.0 v1.0.0
```
Now you have a new branch starting from the tagged commit.

## 9. Practical real-world example

Let's understand how developers use tags in an actual project.

Imagine you are developing an e-commerce application.

Your workflow might look like this:

### Step 1: Complete development
```
git add .
git commit -m "Complete checkout functionality"
```

### Step 2: Create a release tag
```
git tag -a v1.0.0 -m "E-commerce application release 1.0"
```

### Step 3: Push your code
```
git push origin main
```
### Step 4: Push your tag
```
git push origin v1.0.0
```
### Step 5: Continue development
You add new functionality and commit:
```
git add .
git commit -m "Add discount coupon functionality"
```

### Step 6: Create the next release
```
git tag -a v1.1.0 -m "Added discount coupon functionality"
git push origin main
git push origin v1.1.0
```

Your release history now looks like this:
```
       v1.0.0             v1.1.0
          |                  |
A ---- B ---- C ---- D ---- E ---- F
```

## 10. Important Git tag commands cheat sheet
```
Command                         Purpose
git tag	                        List all tags
git tag v1.0.0	                Create lightweight tag
git tag -a v1.0.0 -m "Release"	Create annotated tag
git tag -l "v1.*"	            Search tags
git show v1.0.0	                Show tag details
git push origin v1.0.0	        Push a specific tag
git push origin --tags	        Push all tags
git tag -d v1.0.0	            Delete local tag
git push origin --delete v1.0.0	Delete remote tag
git checkout v1.0.0	            Checkout a tag
git fetch --tags	            Fetch remote tags
```