use StudentKnowledgeTesting
go

--1. Массовое завершение всех незаверш попыток тестирования
create or alter procedure dbo.uspCompleteGroupAttempts
@AssignmentID int
as
begin
set nocount on;

declare @AttemptID int;

--проверка существования назначения
if not exists (
select *
from dbo.TestAssignment
where AssignmentID = @AssignmentID
)
throw 50017, N'Назначение теста не существует', 1;
--объявление курсора
declare AttemptCursor cursor local static for
select AttemptID
from dbo.Attempt
where AssignmentID = @AssignmentID and CompletedAt is null;

open AttemptCursor;
fetch next from AttemptCursor into @AttemptID;
while @@fetch_status = 0
begin
--завершение попытки
exec dbo.uspCompleteAttempt @AttemptID;
fetch next from AttemptCursor into @AttemptID;
end

close AttemptCursor;
deallocate AttemptCursor;
end
go


-- Проверка AttemptCursor --
--(завершение двух попыток)
--создание попытки у студента
begin tran
exec dbo.uspStartAttempt 4, 1, 1
--выводим все незавершённые попытки группы по информатике
select *
from dbo.Attempt
where AssignmentID = 1 and CompletedAt is null
--вызов процедуры с курсором
exec dbo.uspCompleteGroupAttempts 1
--просмотр незавершённых попыток после выполнения (пустая таблица)
select *
from dbo.Attempt
where AssignmentID = 1 and CompletedAt is null

rollback tran
go