# Academic Course Evaluation System

A decentralized blockchain platform built on Stacks for transparent and tamper-proof academic course evaluations. This system enables educational institutions to manage course offerings, track student enrollments, collect anonymous feedback, and generate performance analytics while ensuring data integrity and preventing fraudulent submissions.

## Features

- **Decentralized Course Management**: Create and manage courses on the blockchain
- **Student Enrollment System**: Track student registrations for evaluation eligibility
- **Anonymous Evaluations**: Submit ratings and feedback with blockchain-verified authenticity
- **Real-time Analytics**: Aggregate course performance metrics and ratings
- **Access Control**: Role-based permissions for administrators and instructors
- **Data Integrity**: Immutable evaluation records with tamper-proof storage

## System Roles

### System Administrator
- Full administrative privileges
- Can create new courses
- Can assign/reassign course instructors
- Can manage student enrollments

### Course Instructor
- Can manage their assigned courses
- Can toggle evaluation periods
- Can enroll/unenroll students
- Can view course analytics

### Students
- Can submit course evaluations (when enrolled and evaluation period is active)
- Cannot modify submissions after submission

## Contract Constants

### Rating System
- Minimum allowed rating: 1
- Maximum allowed rating: 5

### Content Limits
- Maximum course name length: 100 characters
- Maximum feedback text length: 500 characters

### Error Codes
- `ERR-UNAUTHORIZED-ACCESS (100)`: Insufficient permissions
- `ERR-COURSE-DOES-NOT-EXIST (101)`: Course ID not found
- `ERR-COURSE-ALREADY-REGISTERED (102)`: Course already exists
- `ERR-INSUFFICIENT-PRIVILEGES (103)`: User lacks required permissions
- `ERR-RATING-OUT-OF-BOUNDS (104)`: Rating outside 1-5 range
- `ERR-DUPLICATE-EVALUATION-SUBMISSION (105)`: Student already submitted evaluation
- `ERR-STUDENT-NOT-REGISTERED (106)`: Student not enrolled in course
- `ERR-EVALUATION-PERIOD-CLOSED (107)`: Evaluations not currently accepted
- `ERR-INVALID-INPUT-FORMAT (108)`: Invalid input data format
- `ERR-INVALID-COURSE-ID (109)`: Invalid course identifier

## Public Functions

### Course Management

#### `create-new-course`
```clarity
(create-new-course (course-title (string-ascii 100)))
```
Creates a new course in the system. Only system administrators can create courses.

**Parameters:**
- `course-title`: Name of the course (1-100 characters)

**Returns:** Course ID of the newly created course

#### `update-course-instructor`
```clarity
(update-course-instructor (course-id uint) (new-instructor principal))
```
Reassigns a course to a different instructor. Only system administrators can perform this action.

**Parameters:**
- `course-id`: ID of the course to update
- `new-instructor`: Principal address of the new instructor

#### `set-evaluation-status`
```clarity
(set-evaluation-status (course-id uint) (is-active bool))
```
Toggles whether a course is accepting evaluations. Can be called by system administrators or course instructors.

**Parameters:**
- `course-id`: ID of the course
- `is-active`: Whether to accept evaluations (true/false)

### Student Management

#### `enroll-student`
```clarity
(enroll-student (course-id uint) (student-principal principal))
```
Enrolls a student in a course, making them eligible to submit evaluations.

**Parameters:**
- `course-id`: ID of the course
- `student-principal`: Principal address of the student

#### `unenroll-student`
```clarity
(unenroll-student (course-id uint) (student-principal principal))
```
Removes a student's enrollment from a course.

**Parameters:**
- `course-id`: ID of the course
- `student-principal`: Principal address of the student

### Evaluation System

#### `submit-course-evaluation`
```clarity
(submit-course-evaluation (course-id uint) (rating uint) (feedback (string-utf8 500)))
```
Submits an evaluation for a course. Students can only submit one evaluation per course.

**Parameters:**
- `course-id`: ID of the course being evaluated
- `rating`: Rating score (1-5)
- `feedback`: Written feedback (1-500 characters)

**Requirements:**
- Student must be enrolled in the course
- Evaluation period must be active
- Rating must be between 1-5
- No previous evaluation submitted
- Feedback must be valid UTF-8 text

## Read-Only Functions

### Course Information

#### `get-course-details`
```clarity
(get-course-details (course-id uint))
```
Returns complete information about a course including title, instructor, and evaluation status.

#### `get-course-performance-report`
```clarity
(get-course-performance-report (course-id uint))
```
Returns comprehensive performance metrics for a course including average rating, total evaluations, and course details.

#### `get-course-average-rating`
```clarity
(get-course-average-rating (course-id uint))
```
Calculates and returns the average rating for a course.

#### `get-evaluation-count`
```clarity
(get-evaluation-count (course-id uint))
```
Returns the total number of evaluations submitted for a course.

### Student Information

#### `is-student-enrolled`
```clarity
(is-student-enrolled (course-id uint) (student-address principal))
```
Checks if a student is enrolled in a specific course.

#### `get-student-evaluation`
```clarity
(get-student-evaluation (course-id uint) (student-address principal))
```
Retrieves a student's evaluation for a specific course.

### System Information

#### `get-total-courses`
```clarity
(get-total-courses)
```
Returns the total number of courses created in the system.

## Data Storage

### Maps

- **course-registry**: Stores course information (title, instructor, evaluation status)
- **evaluation-submissions**: Stores student evaluations with ratings, feedback, and submission timestamp
- **enrollment-registry**: Tracks student enrollment status for each course
- **course-analytics**: Aggregates course statistics (total rating points, evaluation count)

### Variables

- **next-course-id**: Counter for generating unique course IDs

## Usage Example

1. **Deploy Contract**: Deploy the smart contract to Stacks blockchain
2. **Create Course**: System admin calls `create-new-course` with course title
3. **Enroll Students**: Instructor or admin calls `enroll-student` for each student
4. **Enable Evaluations**: Call `set-evaluation-status` with `true` to open evaluation period
5. **Submit Evaluations**: Students call `submit-course-evaluation` with rating and feedback
6. **View Results**: Use `get-course-performance-report` to view aggregated results
7. **Close Evaluations**: Call `set-evaluation-status` with `false` to close evaluation period

## Security Features

- **Access Control**: Role-based permissions prevent unauthorized actions
- **Duplicate Prevention**: Students cannot submit multiple evaluations for the same course
- **Input Validation**: All inputs are validated for format and constraints
- **Immutable Records**: Evaluations cannot be modified once submitted
- **Enrollment Verification**: Only enrolled students can submit evaluations

## Development

This smart contract is written in Clarity for the Stacks blockchain. To deploy and interact with this contract, you'll need:

- Stacks CLI tools
- A Stacks wallet for deployment
- Understanding of Clarity syntax and blockchain interactions