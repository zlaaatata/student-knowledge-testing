use StudentKnowledgeTesting
--1. Дисциплины
create table dbo.Discipline (
DisciplineID int identity(1,1) primary key,
Name nvarchar(100) not null unique,
Description nvarchar(500) null
)
go
--2. Преподаватели
create table dbo.Teacher(
TeacherID int identity(1,1) primary key,
LastName nvarchar(50) not null,
FirstName nvarchar(50) not null,
MiddleName nvarchar(50) null,
Email nvarchar(100) not null unique
)
go
--3. Студенческие группы
go
create table dbo.StudentGroup(
GroupID int identity(1,1) primary key,
GroupCode nvarchar(30) not null unique
)
--4. Студенты
go
create table dbo.Student(
StudentID int identity(1,1) primary key,
GroupID int not null,
LastName nvarchar(50) not null,
FirstName nvarchar(50) not null,
MiddleName nvarchar(50) null,
Email nvarchar(100) not null unique,
foreign key (GroupID) references dbo.StudentGroup(GroupID)
)
--5. Тесты
go
create table dbo.Test(
TestID int identity(1,1) primary key,
DisciplineID int not null,
Title nvarchar(200) not null,
PassingPercent decimal(5,2) not null default 60.00,
check (PassingPercent>0 and PassingPercent <=100),
foreign key (DisciplineID) references dbo.Discipline(DisciplineID)
)
--6. Вопросы
go
create table dbo.Question(
QuestionID int identity(1,1) primary key,
DisciplineID int not null,
QuestionText nvarchar(1000) not null,
foreign key (DisciplineID) references dbo.Discipline(DisciplineID)
)
--7. Варианты ответов
go
create table dbo.AnswerOption (
AnswerOptionID int identity(1,1) primary key,
QuestionID int not null,
OptionText nvarchar(1000) not null,
IsCorrect bit not null default 0,
foreign key (QuestionID) references dbo.Question(QuestionID)
)
--8. Вопросы тестов
go
create table dbo.TestQuestion (
TestID int not null,
QuestionID int not null,
QuestionOrder int not null,
check (QuestionOrder > 0),
primary key (TestID, QuestionID),
unique (TestID, QuestionOrder),
foreign key (TestID) references dbo.Test(TestID),
foreign key (QuestionID) references dbo.Question(QuestionID)
)
--9. Назначение тестов группам
go
create table dbo.TestAssignment(
AssignmentID int identity(1,1) primary key,
TestID int not null,
GroupID int not null,
AssignedDate datetime2 not null default sysdatetime(),
unique (TestID, GroupID),
foreign key (TestID) references dbo.Test(TestID),
foreign key (GroupID) references dbo.StudentGroup(GroupID)
)
--10. Попытки прохождения тестов
go
create table dbo.Attempt(
AttemptID int identity(1,1) primary key,
AssignmentID int not null,
StudentID int not null,
TeacherID int not null,
AttemptNumber int not null,
StartedAt datetime2 not null default sysdatetime(),
CompletedAt datetime2 null,
check (AttemptNumber between 1 and 3),
check (CompletedAt is null or CompletedAt >= StartedAt),
unique (AssignmentID, StudentID, AttemptNumber),
foreign key (AssignmentID) references dbo.TestAssignment(AssignmentID),
foreign key (StudentID) references dbo.Student(StudentID),
foreign key (TeacherID) references dbo.Teacher(TeacherID)
)
--11. Ответы студентов
go
create table dbo.AttemptAnswer(
AttemptAnswerID int identity(1,1) primary key,
AttemptID int not null,
QuestionID int not null,
AnswerOptionID int not null,
unique (AttemptID, QuestionID),
foreign key (AttemptID) references dbo.Attempt(AttemptID),
foreign key (QuestionID) references dbo.Question(QuestionID),
foreign key (AnswerOptionID) references dbo.AnswerOption(AnswerOptionID)
)
go