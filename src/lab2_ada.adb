with Ada.Text_IO; use Ada.Text_IO;
with Ada.Integer_Text_IO; use Ada.Integer_Text_IO;
with Ada.Numerics.Discrete_Random;

procedure Lab2_Ada is
begin
   Put("Enter array size: ");

   declare
      Dim : Positive;
      Thread_Num : Positive;
   begin
      Get(Dim);

      Put("Enter number of threads: ");
      Get(Thread_Num);

      declare
         type Int_Array is array (Positive range <>) of Integer;
         type Int_Array_Access is access Int_Array;

         Arr : Int_Array_Access := new Int_Array(1 .. Dim);

         type Min_Result is record
            Min_Value : Integer;
            Min_Index : Positive;
         end record;

         subtype Rand_Value is Integer range 1 .. 100;
         package Rand_Int is new Ada.Numerics.Discrete_Random(Rand_Value);

         subtype Rand_Index is Positive range 1 .. Dim;
         package Rand_Idx is new Ada.Numerics.Discrete_Random(Rand_Index);

         G1 : Rand_Int.Generator;
         G2 : Rand_Idx.Generator;

         procedure Init_Arr is
            Negative_Index : Positive;
         begin
            Rand_Int.Reset(G1);
            Rand_Idx.Reset(G2);

            for I in 1 .. Dim loop
               Arr(I) := Integer(Rand_Int.Random(G1));
            end loop;

            Negative_Index := Positive(Rand_Idx.Random(G2));
            Arr(Negative_Index) := -99;
         end Init_Arr;

         procedure Print_Arr is
         begin
            for I in 1 .. Dim loop
               Put_Line("arr[" & Integer'Image(I) & "] = " & Integer'Image(Arr(I)));
            end loop;
         end Print_Arr;

         function Part_Min(Start_Index, Finish_Index : in Positive) return Min_Result is
            Result : Min_Result;
         begin
            Result.Min_Value := Arr(Start_Index);
            Result.Min_Index := Start_Index;

            if Start_Index < Finish_Index then
               for I in Start_Index + 1 .. Finish_Index loop
                  if Arr(I) < Result.Min_Value then
                     Result.Min_Value := Arr(I);
                     Result.Min_Index := I;
                  end if;
               end loop;
            end if;

            return Result;
         end Part_Min;

         protected type Part_Manager_Type(Thread_Count_Needed : Positive) is
            procedure Set_Part_Min(Local_Min : in Integer; Local_Index : in Positive);
            entry Get_Min(Global_Min : out Integer; Global_Index : out Positive);
         private
            Tasks_Count : Natural := 0;
            Min_Value   : Integer := Integer'Last;
            Min_Index   : Positive := 1;
         end Part_Manager_Type;

         protected body Part_Manager_Type is
            procedure Set_Part_Min(Local_Min : in Integer; Local_Index : in Positive) is
            begin
               if Local_Min < Min_Value then
                  Min_Value := Local_Min;
                  Min_Index := Local_Index;
               end if;

               Tasks_Count := Tasks_Count + 1;
            end Set_Part_Min;

            entry Get_Min(Global_Min : out Integer; Global_Index : out Positive)
              when Tasks_Count = Thread_Count_Needed is
            begin
               Global_Min := Min_Value;
               Global_Index := Min_Index;
            end Get_Min;
         end Part_Manager_Type;

         Part_Manager : Part_Manager_Type(Thread_Num);

         task type Starter_Thread is
            entry Start(Start_Index, Finish_Index : in Positive);
         end Starter_Thread;

         task body Starter_Thread is
            Local_Start  : Positive := 1;
            Local_Finish : Positive := 1;
            Result       : Min_Result;
         begin
            accept Start(Start_Index, Finish_Index : in Positive) do
               Local_Start := Start_Index;
               Local_Finish := Finish_Index;
            end Start;

            Result := Part_Min(Local_Start, Local_Finish);
            Part_Manager.Set_Part_Min(Result.Min_Value, Result.Min_Index);
         end Starter_Thread;

         type Thread_Array is array (Positive range <>) of Starter_Thread;

         function Parallel_Min return Min_Result is
            Result   : Min_Result;
            Threads  : Thread_Array(1 .. Thread_Num);
            Start_I  : Positive;
            Finish_I : Positive;
         begin
            for I in 1 .. Thread_Num loop
               Start_I := ((I - 1) * Dim) / Thread_Num + 1;
               Finish_I := (I * Dim) / Thread_Num;

               Threads(I).Start(Start_I, Finish_I);
            end loop;

            Part_Manager.Get_Min(Result.Min_Value, Result.Min_Index);
            return Result;
         end Parallel_Min;

         Result : Min_Result;
      begin
         Init_Arr;

         if Dim <= 50 then
            Put_Line("Array:");
            Print_Arr;
         end if;

         Result := Parallel_Min;

         New_Line;
         Put_Line("Result:");
         Put_Line("Minimum element: " & Integer'Image(Result.Min_Value));
         Put_Line("Index of minimum element: " & Integer'Image(Result.Min_Index));
      end;
   end;
end Lab2_Ada;